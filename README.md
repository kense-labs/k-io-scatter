# k-io-scatter

K0011 · 分散聚集读写 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

对互不重叠的字节切片做分散读取和聚集写入。先核对全部容量，不分配合并缓冲。sendv 对借用的套接字按实际写入量推进游标，要求片段列表稳定，不保证底层单次系统调用或传输原子性。

## 使用与验证

在消费项目运行 `k add kense-labs/k-io-scatter` 和 `k lock`，然后在源码中使用 `import io_scatter;`。

[实现](io_scatter.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

两段长度各 0–3，中间为空片，目标容量 0–7，起点 0–2。线性拼接独立核对游标、写入量和全部哨兵。端到端遍历七字节的全部切分，另验 readv 短读与回环套接字。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
