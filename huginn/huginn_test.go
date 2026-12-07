package main

import (
	"os"
	"path/filepath"
	"reflect"
	"strings"
	"testing"
	"time"
)

// Shaped like what WoW writes, including "-- [n]" comments, escapes and item links.
const sampleSV = `
RavenwatchDB = {
	["install"] = "675a1b2cabcd",
	["seq"] = 3,
	["lastOut"] = 1796630400,
	["chars"] = {
		["Player-1234-0A1B2C3D"] = {
			["name"] = "Kaan",
			["class"] = "PALADIN",
			["level"] = 23,
			["money"] = 142233,
			["rested"] = 0,
			["prof"] = {
				{
					["n"] = "Blacksmithing",
					["r"] = 142,
					["m"] = 150,
				}, -- [1]
			},
		},
	},
	["log"] = {
		{
			["id"] = "675a1b2cabcd:1",
			["t"] = 1796630100,
			["k"] = "LEVEL",
			["l"] = 23,
			["z"] = "Riverglades",
			["c"] = "Player-1234-0A1B2C3D",
		}, -- [1]
		{
			["id"] = "675a1b2cabcd:2",
			["t"] = 1796630200,
			["k"] = "ITEM",
			["lk"] = "|cff0070dd|Hitem:1234::::::::23:::::|h[Thane's \"Iron\" Bracers]|h|r",
			["z"] = "Hall of Thanes",
		}, -- [2]
		{
			["id"] = "675a1b2cabcd:3",
			["t"] = 1796630300,
			["k"] = "DEATH",
			["z"] = "Line\nTwo \\ \226\128\148",
		}, -- [3]
	},
	["state"] = {
	},
}
RavenwatchOther = nil
`

func TestParseSV(t *testing.T) {
	vars, err := ParseSV(sampleSV)
	if err != nil {
		t.Fatal(err)
	}
	db := vars["RavenwatchDB"].(map[string]any)
	log := db["log"].([]any)
	if len(log) != 3 {
		t.Fatalf("log has %d entries, want 3", len(log))
	}
	item := log[1].(map[string]any)
	if got := item["lk"].(string); !strings.Contains(got, `[Thane's "Iron" Bracers]`) {
		t.Errorf("item link = %q", got)
	}
	if got := log[2].(map[string]any)["z"]; got != "Line\nTwo \\ —" {
		t.Errorf("escapes = %q", got)
	}
	prof := db["chars"].(map[string]any)["Player-1234-0A1B2C3D"].(map[string]any)["prof"].([]any)
	if prof[0].(map[string]any)["r"] != 142.0 {
		t.Errorf("profession rank = %v", prof[0])
	}
}

// What we write must read back as the same data.
func TestWriteLuaRoundTrip(t *testing.T) {
	vars, err := ParseSV(sampleSV)
	if err != nil {
		t.Fatal(err)
	}
	var b strings.Builder
	b.WriteString("X = ")
	WriteLua(&b, vars["RavenwatchDB"], "")
	back, err := ParseSV(b.String())
	if err != nil {
		t.Fatalf("%v\n%s", err, b.String())
	}
	if !reflect.DeepEqual(back["X"], vars["RavenwatchDB"]) {
		t.Error("round trip changed the data")
	}
}

func TestParseSVRejectsCode(t *testing.T) {
	for _, src := range []string{
		`RavenwatchDB = os.execute("x")`,
		`RavenwatchDB = { ["a"] = function() end }`,
		`RavenwatchDB = { 1, 2`,
	} {
		if _, err := ParseSV(src); err == nil {
			t.Errorf("accepted %q", src)
		}
	}
}

// Two players, one shared folder: each one's news must reach the other.
func TestTwoPlayersMeet(t *testing.T) {
	shared := t.TempDir()
	mk := func(name, sv string) *syncer {
		wow := t.TempDir()
		sv = strings.ReplaceAll(sv, "Kaan", name)
		dir := filepath.Join(wow, "WTF", "Account", "ACC", "SavedVariables")
		os.MkdirAll(dir, 0o755)
		os.WriteFile(filepath.Join(dir, "Ravenwatch.lua"), []byte(sv), 0o644)
		addon := filepath.Join(wow, "Interface", "AddOns", "Ravenwatch")
		os.MkdirAll(addon, 0o755)
		os.WriteFile(filepath.Join(addon, "Ravenwatch.toc"), []byte("## Interface: 16002\n"), 0o644)
		return &syncer{cfg: Config{Name: name, WoW: wow, Shared: shared}, seen: map[string]time.Time{}}
	}
	kaan, elif := mk("Kaan", sampleSV), mk("Elif", sampleSV)
	kaan.pass()
	elif.pass()
	kaan.pass() // Kaan picks up Elif's file on the next round

	for who, s := range map[string]*syncer{"Kaan": kaan, "Elif": elif} {
		raw, err := os.ReadFile(filepath.Join(s.cfg.WoW, "Interface", "AddOns", "Ravenwatch_Muninn", "Data.lua"))
		if err != nil {
			t.Fatalf("%s has no Muninn data: %v", who, err)
		}
		vars, err := ParseSV(string(raw))
		if err != nil {
			t.Fatalf("%s Muninn data does not parse: %v", who, err)
		}
		players := vars["RavenwatchMuninn"].(map[string]any)["players"].(map[string]any)
		if _, self := players[who]; self || len(players) != 1 {
			t.Errorf("%s sees players %v, want only the other one", who, keys(players))
		}
		toc, _ := os.ReadFile(filepath.Join(s.cfg.WoW, "Interface", "AddOns", "Ravenwatch_Muninn", "Ravenwatch_Muninn.toc"))
		if !strings.Contains(string(toc), "## Interface: 16002") {
			t.Errorf("%s Muninn toc does not copy the game version:\n%s", who, toc)
		}
	}
}

func keys(m map[string]any) []string {
	var out []string
	for k := range m {
		out = append(out, k)
	}
	return out
}
