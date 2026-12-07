package main

// Reads the subset of Lua that WoW writes into SavedVariables files, and writes
// Lua data back. Output holds literals only, never code, so a friend's file
// can never run anything inside your game.

import (
	"fmt"
	"math"
	"sort"
	"strconv"
	"strings"
)

type luaParser struct {
	s string
	i int
}

// ParseSV returns every top-level `Name = value` assignment in a SavedVariables file.
func ParseSV(src string) (map[string]any, error) {
	p := &luaParser{s: src}
	out := map[string]any{}
	for {
		p.skip()
		if p.i >= len(p.s) {
			return out, nil
		}
		name := p.ident()
		if name == "" {
			return nil, p.errf("expected a variable name")
		}
		p.skip()
		if !p.eat('=') {
			return nil, p.errf("expected '=' after %s", name)
		}
		v, err := p.value()
		if err != nil {
			return nil, err
		}
		out[name] = v
	}
}

func (p *luaParser) errf(format string, a ...any) error {
	line := strings.Count(p.s[:min(p.i, len(p.s))], "\n") + 1
	return fmt.Errorf("line %d: %s", line, fmt.Sprintf(format, a...))
}

func (p *luaParser) skip() {
	for p.i < len(p.s) {
		c := p.s[p.i]
		switch {
		case c == ' ' || c == '\t' || c == '\n' || c == '\r':
			p.i++
		case strings.HasPrefix(p.s[p.i:], "--"):
			for p.i < len(p.s) && p.s[p.i] != '\n' {
				p.i++
			}
		default:
			return
		}
	}
}

func (p *luaParser) eat(c byte) bool {
	p.skip()
	if p.i < len(p.s) && p.s[p.i] == c {
		p.i++
		return true
	}
	return false
}

func (p *luaParser) ident() string {
	start := p.i
	for p.i < len(p.s) {
		c := p.s[p.i]
		if c == '_' || c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z' || p.i > start && c >= '0' && c <= '9' {
			p.i++
			continue
		}
		break
	}
	return p.s[start:p.i]
}

func (p *luaParser) value() (any, error) {
	p.skip()
	if p.i >= len(p.s) {
		return nil, p.errf("unexpected end of file")
	}
	switch c := p.s[p.i]; {
	case c == '{':
		return p.table()
	case c == '"' || c == '\'':
		return p.str()
	case c == '-' || c == '.' || c >= '0' && c <= '9':
		return p.num()
	}
	switch id := p.ident(); id {
	case "true":
		return true, nil
	case "false":
		return false, nil
	case "nil":
		return nil, nil
	default:
		return nil, p.errf("unexpected %q", id)
	}
}

func (p *luaParser) num() (any, error) {
	start := p.i
	for p.i < len(p.s) && strings.IndexByte("+-.0123456789eExXabcdefABCDEF", p.s[p.i]) >= 0 {
		p.i++
	}
	raw := p.s[start:p.i]
	if f, err := strconv.ParseFloat(raw, 64); err == nil {
		return f, nil
	}
	if n, err := strconv.ParseInt(raw, 0, 64); err == nil {
		return float64(n), nil
	}
	return nil, p.errf("bad number %q", raw)
}

func (p *luaParser) str() (string, error) {
	q := p.s[p.i]
	p.i++
	var b strings.Builder
	for p.i < len(p.s) {
		c := p.s[p.i]
		p.i++
		if c == q {
			return b.String(), nil
		}
		if c != '\\' {
			b.WriteByte(c)
			continue
		}
		if p.i >= len(p.s) {
			break
		}
		e := p.s[p.i]
		p.i++
		switch e {
		case 'n':
			b.WriteByte('\n')
		case 'r':
			b.WriteByte('\r')
		case 't':
			b.WriteByte('\t')
		case 'a':
			b.WriteByte('\a')
		case 'b':
			b.WriteByte('\b')
		case 'f':
			b.WriteByte('\f')
		case 'v':
			b.WriteByte('\v')
		case '\n':
			b.WriteByte('\n')
		default:
			if e >= '0' && e <= '9' {
				n := int(e - '0')
				for k := 0; k < 2 && p.i < len(p.s) && p.s[p.i] >= '0' && p.s[p.i] <= '9'; k++ {
					n = n*10 + int(p.s[p.i]-'0')
					p.i++
				}
				if n > 255 {
					return "", p.errf("bad escape \\%d", n)
				}
				b.WriteByte(byte(n))
			} else {
				b.WriteByte(e) // \\ \" \'
			}
		}
	}
	return "", p.errf("unterminated string")
}

// Tables whose keys are exactly 1..n become []any, all others map[string]any.
func (p *luaParser) table() (any, error) {
	p.i++ // {
	type entry struct {
		key any
		val any
	}
	var entries []entry
	next := 1.0
	for {
		if p.eat('}') {
			break
		}
		var key any
		p.skip()
		if p.i < len(p.s) && p.s[p.i] == '[' {
			p.i++
			k, err := p.value()
			if err != nil {
				return nil, err
			}
			if !p.eat(']') || !p.eat('=') {
				return nil, p.errf("expected ']' and '='")
			}
			key = k
		} else {
			save := p.i
			if id := p.ident(); id != "" && id != "true" && id != "false" && id != "nil" && p.eat('=') {
				key = id
			} else {
				p.i = save
				key = next
				next++
			}
		}
		v, err := p.value()
		if err != nil {
			return nil, err
		}
		if v != nil {
			entries = append(entries, entry{key, v})
		}
		if !p.eat(',') && !p.eat(';') {
			if p.eat('}') {
				break
			}
			return nil, p.errf("expected ',' or '}'")
		}
	}
	isArray := true
	for i, e := range entries {
		if f, ok := e.key.(float64); !ok || f != float64(i+1) {
			isArray = false
			break
		}
	}
	if isArray {
		arr := make([]any, len(entries))
		for i, e := range entries {
			arr[i] = e.val
		}
		return arr, nil
	}
	m := make(map[string]any, len(entries))
	for _, e := range entries {
		switch k := e.key.(type) {
		case string:
			m[k] = e.val
		case float64:
			m[strconv.FormatFloat(k, 'f', -1, 64)] = e.val
		default:
			m[fmt.Sprint(k)] = e.val
		}
	}
	return m, nil
}

// WriteLua writes v as a Lua literal. Map keys are sorted so the output is stable.
func WriteLua(b *strings.Builder, v any, indent string) {
	switch x := v.(type) {
	case nil:
		b.WriteString("nil")
	case bool:
		b.WriteString(strconv.FormatBool(x))
	case float64:
		if math.IsNaN(x) || math.IsInf(x, 0) {
			b.WriteString("0")
		} else {
			b.WriteString(strconv.FormatFloat(x, 'f', -1, 64))
		}
	case string:
		b.WriteString(quote(x))
	case []any:
		b.WriteString("{\n")
		for _, e := range x {
			b.WriteString(indent + "\t")
			WriteLua(b, e, indent+"\t")
			b.WriteString(",\n")
		}
		b.WriteString(indent + "}")
	case map[string]any:
		keys := make([]string, 0, len(x))
		for k := range x {
			keys = append(keys, k)
		}
		sort.Strings(keys)
		b.WriteString("{\n")
		for _, k := range keys {
			b.WriteString(indent + "\t[" + quote(k) + "] = ")
			WriteLua(b, x[k], indent+"\t")
			b.WriteString(",\n")
		}
		b.WriteString(indent + "}")
	default:
		b.WriteString("nil")
	}
}

func quote(s string) string {
	var b strings.Builder
	b.WriteByte('"')
	for i := 0; i < len(s); i++ {
		c := s[i]
		switch {
		case c == '"' || c == '\\':
			b.WriteByte('\\')
			b.WriteByte(c)
		case c == '\n':
			b.WriteString(`\n`)
		case c < 32 || c == 127:
			fmt.Fprintf(&b, "\\%03d", c)
		default:
			b.WriteByte(c)
		}
	}
	b.WriteByte('"')
	return b.String()
}
