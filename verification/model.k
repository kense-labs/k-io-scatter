import std;
import io_scatter from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    var k = 0;
    for l in 4 { for r in 4 { for cap in 8 { for prefix in 3 {
        let chunks = ["ABC"[0..l], "", "xyz"[0..r]]; var dst: u8[8] = [42; 8]; var pos = prefix;
        let rc = io_scatter::writev(chunks[..], dst[0..cap], pos);
        let want = prefix + l + r <= cap; var expected = str(""); expected.append(chunks[0]); expected.append(chunks[2]);
        var ok = pos == (if want { prefix + l + r } else { prefix });
        for j in 8 {
            if want && j >= prefix && j < prefix + l + r { ok = ok && dst[j] == expected[j - prefix]; } else { ok = ok && dst[j] == 42; }
        }
        law(k, want, rc >= 0, ok && (!want || rc == l + r)); k += 1;
    } } } }
}
