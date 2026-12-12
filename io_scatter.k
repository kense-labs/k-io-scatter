namespace io_scatter;
import std;
import net;
fn scatter_diagnostic(rc: i64) -> const u8[:] {
    if rc == -1 { return "invalid cursor"; } if rc == -2 { return "insufficient capacity"; } if rc == -3 { return "transport error"; } return "ok";
}
fn writev(chunks: const u8[:][:], dst: u8[:], pos: i64&) -> i64 {
    if pos < 0 || pos > dst.len { return -1; }
    var room = dst.len - pos;
    for chunk in chunks { if chunk.len > room { return -2; } room -= chunk.len; }
    let start = pos;
    for chunk in chunks { for c in chunk { dst[pos] = c; pos += 1; } }
    return pos - start;
}
fn readv(src: const u8[:], pos: i64&, outputs: u8[:][:]) -> i64 {
    if pos < 0 || pos > src.len { return -1; }
    var left = src.len - pos;
    for buf in outputs { if buf.len > left { return -2; } left -= buf.len; }
    let start = pos;
    for buf in outputs { for j in buf.len { buf[j] = src[pos]; pos += 1; } }
    return pos - start;
}
// Advances through a stable list of slices. One call writes at most one nonempty segment.
struct Cursor { segment: i64 = 0, offset: i64 = 0, }
fn sendv(fd: i64, chunks: const u8[:][:], cursor: Cursor&) -> i64 {
    if fd <= 0 || cursor.segment < 0 || cursor.segment > chunks.len || cursor.offset < 0 { return -1; }
    var c = cursor;
    while c.segment < chunks.len {
        let data = chunks[c.segment]; if c.offset > data.len { return -1; }
        if c.offset == data.len { c.segment += 1; c.offset = 0; continue; }
        let n = net::write(fd, data[c.offset..]); if n <= 0 { return -3; }
        c.offset += n; if c.offset == data.len { c.segment += 1; c.offset = 0; } cursor = c; return n;
    }
    if c.offset != 0 { return -1; } cursor = c; return 0;
}
