namespace io_scatter;
import std;
import net;
inline fn scatter_diagnostic(rc: i64) -> const u8[:] {
    if rc == -1 { return "invalid cursor"; } if rc == -2 { return "insufficient capacity"; } if rc == -3 { return "transport error"; } return "ok";
}
inline fn total_len(chunks: const u8[:][:]) -> i64 {
    var total = 0;
    for chunk in chunks { total += chunk.len; }
    return total;
}
inline fn writev(chunks: const u8[:][:], dst: u8[:], pos: i64&) -> i64 {
    let start = pos;
    if start < 0 || start > dst.len { return -1; }
    var room = dst.len - start;
    for chunk in chunks { if chunk.len > room { return -2; } room -= chunk.len; }
    var p = start;
    for chunk in chunks {
        let n = chunk.len;
        if n > 0 {
            let end = p + n;
            let d = dst[p..end];
            for i in n { d[i] = chunk[i]; }
            p = end;
        }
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
        let n = buf.len;
        if n > 0 {
            let end = p + n;
            let s = src[p..end];
            for j in n { buf[j] = s[j]; }
            p = end;
        }
    }
    pos = p; return p - start;
}
inline fn readv_partial(src: const u8[:], pos: i64&, outputs: u8[:][:]) -> i64 {
    let start = pos;
    if start < 0 || start > src.len { return -1; }
    var p = start;
    for buf in outputs {
        let left = src.len - p;
        if left == 0 { break; }
        let n = if buf.len < left { buf.len } else { left };
        if n > 0 {
            let s = src[p..p + n];
            for j in n { buf[j] = s[j]; }
            p += n;
        }
    }
    pos = p; return p - start;
}
// Advances through a stable list of slices. One call writes at most one nonempty segment.
struct Cursor { segment: i64 = 0, offset: i64 = 0, }
inline fn remaining_len(chunks: const u8[:][:], cursor: Cursor) -> i64 {
    if cursor.segment < 0 || cursor.segment > chunks.len || cursor.offset < 0 { return -1; }
    if cursor.segment == chunks.len {
        return if cursor.offset == 0 { 0 } else { -1 };
    }
    let first = chunks[cursor.segment];
    if cursor.offset > first.len { return -1; }
    var rem = first.len - cursor.offset;
    for i in cursor.segment + 1..chunks.len { rem += chunks[i].len; }
    return rem;
}
inline fn advance(chunks: const u8[:][:], cursor: Cursor&, n: i64) -> i64 {
    if n < 0 || cursor.segment < 0 || cursor.segment > chunks.len || cursor.offset < 0 { return -1; }
    if cursor.segment == chunks.len {
        return if cursor.offset == 0 { 0 } else { -1 };
    }
    if cursor.offset > chunks[cursor.segment].len { return -1; }
    var c = cursor;
    var left = n;
    var moved = 0;
    while c.segment < chunks.len {
        let data = chunks[c.segment];
        let avail = data.len - c.offset;
        if avail == 0 { c.segment += 1; c.offset = 0; continue; }
        if left == 0 { break; }
        let take = if left < avail { left } else { avail };
        c.offset += take;
        left -= take;
        moved += take;
        if c.offset == data.len { c.segment += 1; c.offset = 0; }
    }
    cursor = c;
    return moved;
}
inline fn writev_partial(chunks: const u8[:][:], cursor: Cursor&, dst: u8[:], pos: i64&) -> i64 {
    let start = pos;
    if start < 0 || start > dst.len || cursor.segment < 0 || cursor.segment > chunks.len || cursor.offset < 0 { return -1; }
    if cursor.segment == chunks.len {
        return if cursor.offset == 0 { 0 } else { -1 };
    }
    if cursor.offset > chunks[cursor.segment].len { return -1; }
    var c = cursor;
    var p = start;
    while c.segment < chunks.len {
        let data = chunks[c.segment];
        let avail = data.len - c.offset;
        if avail == 0 { c.segment += 1; c.offset = 0; continue; }
        let room = dst.len - p;
        if room == 0 { break; }
        let take = if room < avail { room } else { avail };
        let s = data[c.offset..c.offset + take];
        let d = dst[p..p + take];
        for i in take { d[i] = s[i]; }
        p += take;
        c.offset += take;
        if c.offset == data.len { c.segment += 1; c.offset = 0; }
    }
    cursor = c;
    pos = p;
    return p - start;
}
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
