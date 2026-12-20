# k-io-scatter

K0011 · 分散聚集读写 · **v0.2.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

对互不重叠的字节切片做分散读取和聚集写入。先核对全部容量，不分配合并缓冲。sendv 对借用的套接字按实际写入量推进游标，要求片段列表稳定，不保证底层单次系统调用或传输原子性。

## 架构与安装

公开接口与实现位于 [`io_scatter.k`](io_scatter.k)。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import io_scatter;`：

```sh
k add kense-labs/k-io-scatter --version "^0.2.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](io_scatter.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：两段长度各 0–3，中间为空片，目标容量 0–7，起点 0–2。线性拼接独立核对游标、写入量和全部哨兵。端到端遍历七字节的全部切分，另验 readv 短读与回环套接字。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
