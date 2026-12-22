# 有限域契约验证

- 实现提交 `c59f9bcf54e9aa0dd2a1af5686d3745267c6c36e`，工具 `k v0.8.5 (runtime 05df1a2ae2ee)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为对互不重叠的字节切片做分散读取和聚集写入。先核对全部容量，不分配合并缓冲。sendv 对借用的套接字按实际写入量推进游标，要求片段列表稳定，不保证底层单次系统调用或传输原子性。
- [独立判据及枚举](model.k) 生成 392 个观察值，期望为真的有 200 个，为假的有 192 个。
- 输入边界为两段长度各 0–3，中间为空片，目标容量 0–7，起点 0–2。线性拼接独立核对游标、写入量和全部哨兵。端到端遍历七字节的全部切分，另验 readv 短读与回环套接字。
- 契约文件 SHA-256 为 `254bb3af1d122fe630dfffed6e1acdbb6175e28d9711b39412a5a78996442cda`。

## 结果

```text
states: 783 generated, 392 distinct, 0 left on queue, depth 2
actions (times enabled): Done=391 Evaluate=391
VERDICT: PASS
states: 785 generated, 393 distinct, 0 left on queue, depth 2
actions (times enabled): Done=392 Evaluate=392
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `chunk.len > room` 改为 `chunk.len >= room` 后，第 0 号观察值出现反例。预期 1，实际 0，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
