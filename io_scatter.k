namespace io_scatter;
import std;
import net;
inline fn scatter_diagnostic(rc: i64) -> const u8[:] {
    if rc == -1 { return "invalid cursor"; } if rc == -2 { return "insufficient capacity"; } if rc == -3 { return "transport error"; } return "ok";
}
inline fn writev(chunks: const u8[:][:], dst: u8[:], pos: i64&) -> i64 {
    let start = pos;
    if start < 0 || start > dst.len { return -1; }
    var room = dst.len - start;
    for chunk in chunks { if chunk.len > room { return -2; } room -= chunk.len; }
    var p = start;
    for chunk in chunks {
        let p0 = p; let end = p0 + chunk.len;
        if p0 >= 0 && p0 <= end && end <= dst.len {
            let d = dst[p0..end];
            let n = if d.len < chunk.len { d.len } else { chunk.len };
            for i in n { d[i] = chunk[i]; }
        }
        p = end;
    }
    pos = p; return p - start;
}
inline fn readv(src: const u8[:], pos: i64&, outputs: u8[:][:]) -> i64 {
    let start = pos;
    if start < 0 || start > src.len { return -1; }
    var left = src.len - start;
    for buf in outputs { if buf.len > left { return -2; } left -= buf.len; }
    var p = start;
    for buf in outputs {
        let p0 = p; let end = p0 + buf.len;
        if p0 >= 0 && p0 <= end && end <= src.len {
            let s = src[p0..end];
            let n = if buf.len < s.len { buf.len } else { s.len };
            for j in n { buf[j] = s[j]; }
        }
        p = end;
    }
    pos = p; return p - start;
}
// Advances through a stable list of slices. One call writes at most one nonempty segment.
struct Cursor { segment: i64 = 0, offset: i64 = 0, }
inline fn sendv(fd: i64, chunks: const u8[:][:], cursor: Cursor&) -> i64 {
    if fd <= 0 || cursor.segment < 0 || cursor.segment > chunks.len || cursor.offset < 0 { return -1; }
    var c = cursor;
    while c.segment < chunks.len {
        let seg = c.segment;
        if seg < 0 || seg >= chunks.len { return -1; }
        let data = chunks[seg]; let off = c.offset; if off < 0 || off > data.len { return -1; }
        if off == data.len { c.segment = seg + 1; c.offset = 0; continue; }
        let n = net::write(fd, data[off..]); if n <= 0 { return -3; }
        c.offset = off + n; if c.offset == data.len { c.segment = seg + 1; c.offset = 0; } cursor = c; return n;
    }
    if c.offset != 0 { return -1; } cursor = c; return 0;
}
