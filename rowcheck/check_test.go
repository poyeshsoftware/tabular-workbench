package rowcheck

import (
	"strings"
	"testing"
)

func TestCheck(t *testing.T) {
	var issues []Issue
	data := "\ufeff\"id\";site;qty\n01;A;0\n01;A;2\n01;B;\n2;C\n1;A;\"two\nlines\"\n1;A;2\n"
	s, e := Check(strings.NewReader(data), Options{Delimiter: ';', Key: []string{"id", "site"}, Required: []string{"qty"}}, func(i Issue) { issues = append(issues, i) })
	if e != nil || s != (Summary{2, 4}) || issues[0].FirstLine != 2 || issues[3].FirstLine != 6 || issues[3].Line != 8 {
		t.Fatal(s, e, issues)
	}
}
func TestFailures(t *testing.T) {
	for _, data := range []string{"", "a,a", "a,", "x", "a\n\"oops"} {
		if _, e := Check(strings.NewReader(data), Options{Key: []string{"a"}}, nil); e == nil {
			t.Fatal(data)
		}
	}
}
func TestDistinct(t *testing.T) {
	s, e := Check(strings.NewReader("a,b\na:b,c\na,b:c\n"), Options{Key: []string{"a", "b"}}, nil)
	if e != nil || s.Valid != 2 {
		t.Fatal(s, e)
	}
}
