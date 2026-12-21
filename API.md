# 分散聚集读写接口草案

建议导入名为 `io_scatter`。以下为讨论用伪签名，未承诺 K ABI。

```text
writev(chunks, dst, pos&) -> i64
readv(src, pos&, outputs) -> i64
writev_partial(chunks, cursor&, dst, pos&) -> i64
readv_partial(src, pos&, outputs) -> i64
total_len(chunks) -> i64
remaining_len(chunks, cursor) -> i64
advance(chunks, cursor&, n) -> i64
sendv(fd, chunks, cursor&) -> i64
scatter_diagnostic(rc) -> const u8[:]
```

| 契约 | 含义 |
| --- | --- |
| 输入 | 流分片，首个夹具使用「为分散聚集读写构造最小有效流分片，调用 writev。对照组覆盖空分片、逐字节分片与整段输入」 |
| 成功 | 返回已消费长度与剩余字节，可按[验收用例](ACCEPTANCE.md)复核 |
| 失败 | 保留错误分类和出错上下文。容量不足时不覆盖未消费字节 |
| 生命周期 | 调用方持有输入。跨调用保存的数据须显式复制或转移所有权 |
