// Huginn: Ravenwatch's courier. It flies your Ravenwatch log to a shared folder when you
// log out, and brings your friends' logs back into the game as the
// Ravenwatch_Muninn addon, which WoW loads the next time you log in.
package main

import (
	"bufio"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"runtime"
	"sort"
	"strings"
	"time"
)

const (
	maxLog       = 1000
	interval     = 10 * time.Second
	defaultIface = "16001"
)

type Config struct {
	Name   string `json:"name"`   // how your friends see you, e.g. "Kaan"
	WoW    string `json:"wow"`    // the game folder that holds Interface and WTF, e.g. .../World of Warcraft/_forever_
	Shared string `json:"shared"` // a folder all three of you sync (Google Drive, Dropbox, OneDrive...)
}

type Export struct {
	Name    string         `json:"name"`
	Updated int64          `json:"updated"`
	Chars   map[string]any `json:"chars"`
	Log     []any          `json:"log"`
}

func main() {
	once := flag.Bool("once", false, "sync one time and exit")
	setup := flag.Bool("setup", false, "ask the setup questions again")
	cfgPath := flag.String("config", "", "config file (default: in your user config folder)")
	flag.Parse()

	if *cfgPath == "" {
		dir, err := os.UserConfigDir()
		if err != nil {
			fatal(err)
		}
		*cfgPath = filepath.Join(dir, "Ravenwatch", "huginn.json")
	}
	cfg, err := loadConfig(*cfgPath)
	if err != nil || *setup {
		cfg = wizard(cfg)
		if err := saveConfig(*cfgPath, cfg); err != nil {
			fatal(err)
		}
		say("Settings saved: %s", *cfgPath)
	}
	if err := check(cfg); err != nil {
		fatal(err)
	}

	say("Huginn is flying. %s ↔ %s", cfg.Name, cfg.Shared)
	s := &syncer{cfg: cfg, seen: map[string]time.Time{}}
	for {
		s.pass()
		if *once {
			return
		}
		time.Sleep(interval)
	}
}

type syncer struct {
	cfg  Config
	seen map[string]time.Time // file -> mod time already handled
}

func (s *syncer) changed(path string) (bool, time.Time) {
	st, err := os.Stat(path)
	if err != nil {
		return false, time.Time{}
	}
	return !st.ModTime().Equal(s.seen[path]), st.ModTime()
}

// One round: send mine out, bring theirs in.
func (s *syncer) pass() {
	s.sendMine()
	s.bringTheirs()
}

func (s *syncer) sendMine() {
	files, _ := filepath.Glob(filepath.Join(s.cfg.WoW, "WTF", "Account", "*", "SavedVariables", "Ravenwatch.lua"))
	dirty := false
	stamps := map[string]time.Time{}
	for _, f := range files {
		if ch, mt := s.changed(f); ch {
			dirty = true
			stamps[f] = mt
		}
	}
	if !dirty {
		return
	}
	out := Export{Name: s.cfg.Name, Updated: time.Now().Unix(), Chars: map[string]any{}}
	ids := map[string]bool{}
	for _, f := range files {
		raw, err := os.ReadFile(f)
		if err != nil {
			continue
		}
		vars, err := ParseSV(string(raw))
		if err != nil {
			say("Could not read %s yet (%v). Trying again shortly.", f, err)
			return // WoW may be writing it right now; keep it dirty
		}
		db, _ := vars["RavenwatchDB"].(map[string]any)
		if chars, ok := db["chars"].(map[string]any); ok {
			for k, v := range chars {
				out.Chars[k] = v
			}
		}
		if log, ok := db["log"].([]any); ok {
			for _, e := range log {
				if m, ok := e.(map[string]any); ok {
					if id, _ := m["id"].(string); id != "" && !ids[id] {
						ids[id] = true
						out.Log = append(out.Log, m)
					}
				}
			}
		}
	}
	sort.SliceStable(out.Log, func(i, j int) bool { return num(out.Log[i], "t") < num(out.Log[j], "t") })
	if len(out.Log) > maxLog {
		out.Log = out.Log[len(out.Log)-maxLog:]
	}
	data, _ := json.MarshalIndent(out, "", " ")
	if err := writeAtomic(filepath.Join(s.cfg.Shared, safeName(s.cfg.Name)+".json"), data); err != nil {
		say("Could not write to the shared folder: %v", err)
		return
	}
	for f, mt := range stamps {
		s.seen[f] = mt
	}
	say("Sent your news: %d characters, %d events.", len(out.Chars), len(out.Log))
}

func (s *syncer) bringTheirs() {
	files, _ := filepath.Glob(filepath.Join(s.cfg.Shared, "*.json"))
	target := filepath.Join(s.cfg.WoW, "Interface", "AddOns", "Ravenwatch_Muninn", "Data.lua")
	dirty := !exists(target)
	stamps := map[string]time.Time{}
	for _, f := range files {
		if ch, mt := s.changed(f); ch {
			dirty = true
			stamps[f] = mt
		}
	}
	if !dirty {
		return
	}
	// Sync tools sometimes leave conflict copies ("Kaan (1).json"); keep the newest per name.
	friends := map[string]any{}
	newest := map[string]int64{}
	for _, f := range files {
		raw, err := os.ReadFile(f)
		if err != nil {
			continue
		}
		var e Export
		if json.Unmarshal(raw, &e) != nil || e.Name == "" || strings.EqualFold(e.Name, s.cfg.Name) {
			continue
		}
		if e.Updated > newest[e.Name] {
			newest[e.Name] = e.Updated
			friends[e.Name] = map[string]any{"updated": float64(e.Updated), "chars": e.Chars, "log": e.Log}
		}
	}
	if err := writeMuninn(s.cfg.WoW, friends); err != nil {
		say("Could not write the Ravenwatch_Muninn addon: %v", err)
		return
	}
	for f, mt := range stamps {
		s.seen[f] = mt
	}
	names := make([]string, 0, len(friends))
	for n := range friends {
		names = append(names, n)
	}
	sort.Strings(names)
	if len(names) > 0 {
		say("News from %s is ready. You will see it at your next login or /reload.", strings.Join(names, ", "))
	}
}

func writeMuninn(wow string, friends map[string]any) error {
	dir := filepath.Join(wow, "Interface", "AddOns", "Ravenwatch_Muninn")
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return err
	}
	toc := fmt.Sprintf(`## Interface: %s
## Title: |cffb48cffRavenwatch|r Muninn
## Notes: Your friends' news, brought by Huginn. Written automatically, do not edit.
## LoadOnDemand: 0

Data.lua
`, ifaceOf(wow))
	var b strings.Builder
	b.WriteString("-- Written by Huginn. Every run replaces this file.\n")
	b.WriteString("RavenwatchMuninn = ")
	WriteLua(&b, map[string]any{"gen": float64(time.Now().Unix()), "players": friends}, "")
	b.WriteString("\n")
	if err := writeAtomic(filepath.Join(dir, "Ravenwatch_Muninn.toc"), []byte(toc)); err != nil {
		return err
	}
	return writeAtomic(filepath.Join(dir, "Data.lua"), []byte(b.String()))
}

// Use the same game version as the installed Ravenwatch, so WoW never calls Muninn out of date.
var ifaceRe = regexp.MustCompile(`(?m)^## Interface:\s*([0-9, ]+)`)

func ifaceOf(wow string) string {
	raw, err := os.ReadFile(filepath.Join(wow, "Interface", "AddOns", "Ravenwatch", "Ravenwatch.toc"))
	if m := ifaceRe.FindSubmatch(raw); err == nil && m != nil {
		return strings.TrimSpace(string(m[1]))
	}
	return defaultIface
}

// ---- setup -----------------------------------------------------------------

func wizard(old Config) Config {
	in := bufio.NewReader(os.Stdin)
	ask := func(q, def string) string {
		if def != "" {
			fmt.Printf("%s [%s]: ", q, def)
		} else {
			fmt.Printf("%s: ", q)
		}
		line, _ := in.ReadString('\n')
		if line = strings.TrimSpace(line); line == "" {
			return def
		}
		return strings.Trim(line, `"'`)
	}
	fmt.Println("\nHuginn setup. Press Enter to keep the value in brackets.")
	c := old
	c.Name = ask("Your name, as your friends will see it", c.Name)
	if c.WoW == "" {
		c.WoW = guessWoW()
	}
	c.WoW = ask("WoW Forever game folder (the one that holds Interface and WTF)", c.WoW)
	c.Shared = ask("Shared folder that all of you sync (Google Drive, Dropbox, OneDrive...)", c.Shared)
	return c
}

func guessWoW() string {
	var bases []string
	switch runtime.GOOS {
	case "windows":
		bases = []string{`C:\Program Files (x86)\World of Warcraft`, `C:\Program Files\World of Warcraft`, `D:\World of Warcraft`, `D:\Games\World of Warcraft`}
	case "darwin":
		bases = []string{"/Applications/World of Warcraft"}
	}
	for _, b := range bases {
		for _, sub := range []string{"_forever_", "_camelot_"} {
			if p := filepath.Join(b, sub); exists(p) {
				return p
			}
		}
	}
	return ""
}

func check(c Config) error {
	switch {
	case safeName(c.Name) == "":
		return errors.New("name is empty. Run again with -setup")
	case !exists(filepath.Join(c.WoW, "Interface")) && !exists(filepath.Join(c.WoW, "WTF")):
		return fmt.Errorf("%q does not look like a WoW game folder (no Interface or WTF inside). Run again with -setup", c.WoW)
	case !exists(c.Shared):
		return fmt.Errorf("shared folder %q does not exist. Run again with -setup", c.Shared)
	}
	return nil
}

func loadConfig(path string) (Config, error) {
	var c Config
	raw, err := os.ReadFile(path)
	if err != nil {
		return c, err
	}
	return c, json.Unmarshal(raw, &c)
}

func saveConfig(path string, c Config) error {
	if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
		return err
	}
	data, _ := json.MarshalIndent(c, "", "  ")
	return writeAtomic(path, data)
}

// ---- helpers ---------------------------------------------------------------

func writeAtomic(path string, data []byte) error {
	tmp := path + ".tmp"
	if err := os.WriteFile(tmp, data, 0o644); err != nil {
		return err
	}
	return os.Rename(tmp, path)
}

func exists(p string) bool { _, err := os.Stat(p); return err == nil }

var unsafeChars = regexp.MustCompile(`[^\p{L}\p{N}_-]+`)

func safeName(s string) string { return unsafeChars.ReplaceAllString(strings.TrimSpace(s), "") }

func num(v any, key string) float64 {
	m, _ := v.(map[string]any)
	f, _ := m[key].(float64)
	return f
}

func say(format string, a ...any) {
	fmt.Printf("%s  %s\n", time.Now().Format("15:04:05"), fmt.Sprintf(format, a...))
}

func fatal(err error) {
	say("Error: %v", err)
	if runtime.GOOS == "windows" {
		fmt.Print("Press Enter to close.")
		bufio.NewReader(os.Stdin).ReadString('\n')
	}
	os.Exit(1)
}
