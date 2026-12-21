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
    let sample = ["ABC", "", "xyz"];
    for lim in 8 {
        var dst: u8[8] = [0; 8]; var pos = 0; var cur = io_scatter::Cursor { .. };
        let w1 = io_scatter::writev_partial(sample[..], cur, dst[0..lim], pos);
        let rem = io_scatter::remaining_len(sample[..], cur);
        let want_w1 = if lim < 6 { lim } else { 6 };
        let ok_w = w1 == want_w1 && pos == want_w1 && rem == 6 - want_w1 && io_scatter::total_len(sample[..]) == 6;
        var adv = io_scatter::Cursor { .. };
        let mv = io_scatter::advance(sample[..], adv, lim);
        let ok_a = mv == want_w1 && io_scatter::remaining_len(sample[..], adv) == 6 - want_w1;
        var o1: u8[2] = [0; 2]; var o2: u8[5] = [0; 5]; var outs = [o1[..], o2[..]]; var rp = 0;
        let rn = io_scatter::readv_partial(dst[0..w1], rp, outs[..]);
        let ok_r = rn == w1 && rp == w1;
        law(k, true, ok_w && ok_a && ok_r, ok_w && ok_a && ok_r); k += 1;
    }
}
