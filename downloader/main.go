// Command downloader is a small HTTP service that searches YouTube and
// downloads audio into the Navidrome music folder using yt-dlp.
package main

import (
	"bufio"
	"context"
	"crypto/subtle"
	_ "embed"
	"encoding/json"
	"io"
	"log"
	"net/http"
	"net/url"
	"os"
	"os/exec"
	"strconv"
	"strings"
	"time"
)

//go:embed index.html
var indexHTML []byte

const (
	maxQueryLen   = 200
	searchResults = 10
	searchTimeout = 30 * time.Second
	outputPattern = "%(artist,uploader)s/%(artist,uploader)s-%(title)s.m4a"
)

type server struct {
	apiKey   []byte
	musicDir string
	ytdlp    string
	slots    chan struct{} // bounds concurrent downloads
}

type searchResult struct {
	Title     string `json:"title"`
	Artist    string `json:"artist"`
	URL       string `json:"url"`
	Duration  int    `json:"duration"`
	Thumbnail string `json:"thumbnail"`
}

func main() {
	key := os.Getenv("API_KEY")
	if key == "" {
		log.Fatal("API_KEY must be set")
	}
	s := &server{
		apiKey:   []byte(key),
		musicDir: env("MUSIC_DIR", "/music"),
		ytdlp:    env("YTDLP_PATH", "/usr/local/bin/yt-dlp"),
		slots:    make(chan struct{}, 2),
	}

	mux := http.NewServeMux()
	mux.HandleFunc("GET /{$}", func(w http.ResponseWriter, _ *http.Request) {
		w.Header().Set("Content-Type", "text/html; charset=utf-8")
		w.Write(indexHTML)
	})
	mux.HandleFunc("GET /api/ping", s.auth(func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusNoContent)
	}))
	mux.HandleFunc("GET /api/search", s.auth(s.handleSearch))
	mux.HandleFunc("POST /api/download", s.auth(s.handleDownload))

	addr := env("ADDR", ":5000")
	log.Printf("listening on %s, music dir %s", addr, s.musicDir)
	log.Fatal(http.ListenAndServe(addr, mux))
}

func env(name, def string) string {
	if v := os.Getenv(name); v != "" {
		return v
	}
	return def
}

// auth rejects requests whose X-Api-Key header does not match the configured key.
func (s *server) auth(next http.HandlerFunc) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if subtle.ConstantTimeCompare([]byte(r.Header.Get("X-Api-Key")), s.apiKey) != 1 {
			log.Printf("unauthorized %s %s from %s", r.Method, r.URL.Path, r.RemoteAddr)
			http.Error(w, "unauthorized", http.StatusUnauthorized)
			return
		}
		next(w, r)
	}
}

func (s *server) handleSearch(w http.ResponseWriter, r *http.Request) {
	q := strings.TrimSpace(r.URL.Query().Get("q"))
	if q == "" || len(q) > maxQueryLen {
		http.Error(w, "invalid query", http.StatusBadRequest)
		return
	}

	ctx, cancel := context.WithTimeout(r.Context(), searchTimeout)
	defer cancel()
	// The "ytsearchN:" prefix keeps the user input from being parsed as an option.
	cmd := exec.CommandContext(ctx, s.ytdlp, "--flat-playlist", "--dump-json",
		"--no-warnings", "--no-cache-dir", "ytsearch"+strconv.Itoa(searchResults)+":"+q)
	var stderr tailWriter
	cmd.Stderr = &stderr
	out, err := cmd.StdoutPipe()
	if err == nil {
		err = cmd.Start()
	}
	if err != nil {
		log.Printf("search %q: cannot start yt-dlp: %v", q, err)
		http.Error(w, "search failed", http.StatusBadGateway)
		return
	}
	start := time.Now()

	results := make([]searchResult, 0, searchResults)
	sc := bufio.NewScanner(out)
	sc.Buffer(make([]byte, 0, 64<<10), 1<<20)
	for sc.Scan() {
		var e struct {
			ID         string  `json:"id"`
			Title      string  `json:"title"`
			Channel    string  `json:"channel"`
			Uploader   string  `json:"uploader"`
			Duration   float64 `json:"duration"`
			Thumbnails []struct {
				URL string `json:"url"`
			} `json:"thumbnails"`
		}
		if json.Unmarshal(sc.Bytes(), &e) != nil || e.ID == "" {
			continue
		}
		artist := e.Channel
		if artist == "" {
			artist = e.Uploader
		}
		res := searchResult{
			Title:    e.Title,
			Artist:   strings.TrimSuffix(artist, " - Topic"),
			URL:      "https://www.youtube.com/watch?v=" + e.ID,
			Duration: int(e.Duration),
		}
		if n := len(e.Thumbnails); n > 0 {
			res.Thumbnail = e.Thumbnails[n-1].URL
		}
		results = append(results, res)
	}
	err = cmd.Wait()
	log.Printf("search %q: %d results in %s (err=%v) %s",
		q, len(results), time.Since(start).Round(time.Millisecond), err, stderr.String())
	if err != nil && len(results) == 0 {
		http.Error(w, "search failed", http.StatusBadGateway)
		return
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(results)
}

// handleDownload runs yt-dlp and streams its output as plain text. The download
// keeps running if the client disconnects, so closing the app does not abort it.
func (s *server) handleDownload(w http.ResponseWriter, r *http.Request) {
	var req struct {
		URL string `json:"url"`
	}
	if json.NewDecoder(http.MaxBytesReader(w, r.Body, 4<<10)).Decode(&req) != nil || !allowedURL(req.URL) {
		http.Error(w, "invalid url", http.StatusBadRequest)
		return
	}

	select {
	case s.slots <- struct{}{}:
		defer func() { <-s.slots }()
	case <-r.Context().Done():
		return
	}

	w.Header().Set("Content-Type", "text/plain; charset=utf-8")
	var tail tailWriter
	fw := &flushWriter{w: w, f: w.(http.Flusher)}
	out := io.MultiWriter(fw, &tail)
	// "--" ends option parsing so the URL can never be read as a flag.
	// rsgain only writes ReplayGain tags (no re-encode); yt-dlp shell-quotes {}.
	cmd := exec.Command(s.ytdlp, "--no-cache-dir", "--no-part", "--no-playlist",
		"-f", "140/m4a/bestaudio", "--embed-metadata", "--embed-thumbnail",
		"--exec", "after_move:rsgain custom --tagmode=i {}",
		"-o", s.musicDir+"/"+outputPattern, "--", req.URL)
	cmd.Stdout, cmd.Stderr = out, out
	log.Printf("download %s: started", req.URL)
	start := time.Now()
	if err := cmd.Run(); err != nil {
		log.Printf("download %s: failed after %s: %v\n%s",
			req.URL, time.Since(start).Round(time.Millisecond), err, tail.String())
		fw.Write([]byte("[ERROR] download failed\n"))
		return
	}
	log.Printf("download %s: done in %s", req.URL, time.Since(start).Round(time.Millisecond))
	fw.Write([]byte("[INFO] Done.\n"))
}

// allowedURL accepts only https links to YouTube hosts.
func allowedURL(raw string) bool {
	u, err := url.Parse(raw)
	if err != nil || u.Scheme != "https" {
		return false
	}
	switch strings.TrimPrefix(u.Hostname(), "www.") {
	case "youtube.com", "music.youtube.com", "youtu.be":
		return true
	}
	return false
}

// flushWriter flushes after every write and ignores client disconnects so the
// child process is never interrupted by a failed write.
type flushWriter struct {
	w http.ResponseWriter
	f http.Flusher
}

func (fw *flushWriter) Write(p []byte) (int, error) {
	fw.w.Write(p)
	fw.f.Flush()
	return len(p), nil
}

// tailWriter keeps only the last tailSize bytes written to it, enough to log
// why yt-dlp failed without buffering its whole output.
type tailWriter struct{ buf []byte }

const tailSize = 2048

func (t *tailWriter) Write(p []byte) (int, error) {
	t.buf = append(t.buf, p...)
	if over := len(t.buf) - tailSize; over > 0 {
		t.buf = t.buf[over:]
	}
	return len(p), nil
}

func (t *tailWriter) String() string { return strings.TrimSpace(string(t.buf)) }
