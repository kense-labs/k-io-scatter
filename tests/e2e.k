import std;
import io_scatter from "..";
import net;
fn main() {
    let text = "abc\0XYZ";
    for mask in 64 {
        var parts: const u8[:][>..<] = []; var start = 0; parts.push("");
        for j in text.len { if j + 1 == text.len || (mask & (1 << j)) != 0 { parts.push(text[start..j + 1]); start = j + 1; } }
        var dst: u8[9] = [255; 9]; var pos = 1;
        assert(io_scatter::scatter_diagnostic(io_scatter::writev(parts[..], dst[0..7], pos)) == "insufficient capacity" && pos == 1 && dst[1] == 255);
        assert(io_scatter::writev(parts[..], dst[..], pos) == 7 && pos == 8 && dst[1..8] == text && dst[8] == 255);
    }
    var first: u8[2] = [255; 2]; var second: u8[5] = [255; 5]; var views = [first[..], second[..]]; var p = 0;
    assert(io_scatter::readv(text[0..6], p, views[..]) == -2 && first[0] == 255 && p == 0);
    assert(io_scatter::readv(text, p, views[..]) == 7 && first[..] == "ab" && second[..] == "c\0XYZ");
    let l = net::listen_tcp("127.0.0.1", 0); assert(l > 0); defer net::close(l);
    let a = net::connect_tcp("127.0.0.1", net::local_port(l), 1000); assert(a > 0); defer net::close(a);
    let b = net::accept(l, 1000); assert(b > 0); defer net::close(b); assert(net::set_timeout(b, 1000, 1000));
    let chunks = ["abc", "", "\0X", "YZ", ""]; var cursor = io_scatter::Cursor { .. };
    assert(io_scatter::total_len(chunks[..]) == 7);
    assert(io_scatter::remaining_len(chunks[..], cursor) == 7);
    var part_dst: u8[8] = [0; 8]; var part_pos = 0; var part_cur = io_scatter::Cursor { .. };
    assert(io_scatter::writev_partial(chunks[..], part_cur, part_dst[0..4], part_pos) == 4 && part_pos == 4);
    assert(io_scatter::remaining_len(chunks[..], part_cur) == 3);
    assert(io_scatter::writev_partial(chunks[..], part_cur, part_dst[0..8], part_pos) == 3 && part_pos == 7);
    assert(part_dst[0..7] == text && io_scatter::remaining_len(chunks[..], part_cur) == 0);
    var adv_cur = io_scatter::Cursor { .. };
    assert(io_scatter::advance(chunks[..], adv_cur, 4) == 4 && io_scatter::remaining_len(chunks[..], adv_cur) == 3);
    assert(io_scatter::advance(chunks[..], adv_cur, 10) == 3 && io_scatter::remaining_len(chunks[..], adv_cur) == 0);
    var bad_cur = io_scatter::Cursor { segment: -1, offset: 0 };
    assert(io_scatter::remaining_len(chunks[..], bad_cur) == -1 && io_scatter::advance(chunks[..], bad_cur, 1) == -1);
    var r1: u8[3] = [0; 3]; var r2: u8[6] = [0; 6]; var rviews = [r1[..], r2[..]]; var rp = 2;
    assert(io_scatter::readv_partial(text, rp, rviews[..]) == 5 && rp == 7 && r1[..] == "c\0X" && r2[0..2] == "YZ");
    loop { let n = io_scatter::sendv(a, chunks[..], cursor); assert(n >= 0); if n == 0 { break; } }
    var data = str(""); while data.len < 7 { assert(net::read(b, data, 7 - data.len) > 0); }
    assert(data[..] == text && cursor.segment == chunks.len); print("E2E OK");
}
