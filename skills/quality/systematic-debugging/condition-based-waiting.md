# 基于条件的等待（Condition-Based Waiting）

## 概览

不稳定的测试（flaky tests）往往靠拍脑袋写固定延时来猜异步操作什么时候结束。这会埋下竞态条件：在快机器上能过，一到高负载或 CI 环境就挂。

**核心原则：** 等你真正关心的条件达成，而不是靠猜“大概需要多少毫秒”。

## 什么时候用

```dot
digraph when_to_use {
    "测试里用了 setTimeout/sleep？" [shape=diamond];
    "测的本来就是时间行为？" [shape=diamond];
    "注释写清为什么需要固定延时" [shape=box];
    "改用基于条件的等待" [shape=box];

    "测试里用了 setTimeout/sleep？" -> "测的本来就是时间行为？" [label="是"];
    "测的本来就是时间行为？" -> "注释写清为什么需要固定延时" [label="是"];
    "测的本来就是时间行为？" -> "改用基于条件的等待" [label="否"];
}
```

**适用场景：**
- 测试里写了拍脑袋的延时（`setTimeout`、`sleep`、`time.sleep()`）。
- 测试偶发失败（平时能过，高负载或 CI 下就挂）。
- 测试一并行跑就超时。
- 需要等待某个异步操作完成。

**不适用场景：**
- 测的本来就是时间相关逻辑（比如 debounce、throttle 的时间间隔）。
- 即便确实需要固定延时，也必须在注释里写清楚原因。

## 核心写法

```typescript
// ❌ 改之前：瞎猜时间
await new Promise(r => setTimeout(r, 50));
const result = getResult();
expect(result).toBeDefined();

// ✅ 改之后：等条件达成
await waitFor(() => getResult() !== undefined);
const result = getResult();
expect(result).toBeDefined();
```

## 常见模式速查

| 场景 | 写法 |
| --- | --- |
| 等事件到达 | `waitFor(() => events.find(e => e.type === 'DONE'))` |
| 等状态就绪 | `waitFor(() => machine.state === 'ready')` |
| 等数量达标 | `waitFor(() => items.length >= 5)` |
| 等文件生成 | `waitFor(() => fs.existsSync(path))` |
| 等复合条件 | `waitFor(() => obj.ready && obj.value > 10)` |

## 参考实现

通用的轮询等待函数：

```typescript
async function waitFor<T>(
  condition: () => T | undefined | null | false,
  description: string,
  timeoutMs = 5000
): Promise<T> {
  const startTime = Date.now();

  while (true) {
    const result = condition();
    if (result) return result;

    if (Date.now() - startTime > timeoutMs) {
      throw new Error(`Timeout waiting for ${description} after ${timeoutMs}ms`);
    }

    await new Promise(r => setTimeout(r, 10)); // 每 10ms 轮询一次
  }
}
```

完整实现（含实际排障中沉淀出的 `waitForEvent`、`waitForEventCount`、`waitForEventMatch` 等辅助函数）见同目录下的 `condition-based-waiting-example.ts`。

## 常见错误

**❌ 轮询太频繁：** `setTimeout(check, 1)`，白白烧 CPU。
**✅ 正确做法：** 每 10ms 查一次。

**❌ 不设超时：** 条件永远不满足时直接死循环。
**✅ 正确做法：** 必须带超时，并且报错信息要写清等的是什么。

**❌ 读到旧数据：** 在循环外面把状态缓存在变量里。
**✅ 正确做法：** 在循环里面调用 getter，每次拿最新状态。

## 什么时候固定延时是对的

```typescript
// 工具每 100ms 触发一次 tick，需要等 2 个 tick 来验证分段输出
await waitForEvent(manager, 'TOOL_STARTED'); // 第一步：先等触发条件
await new Promise(r => setTimeout(r, 200));   // 第二步：再等确定的时间窗口
// 200ms = 2 个 100ms 的 tick，有理有据且写清注释
```

**必须同时满足三条：**
1. 先用条件等待确认前置事件已经触发。
2. 延时基于确定的时间间隔，不是拍脑袋猜的。
3. 注释里写清楚为什么要等这么久。

## 真实收益

来自一次实际排障（2025-10-03）：
- 修掉了 3 个文件里 15 个 flaky tests
- 通过率：60% → 100%
- 执行耗时缩短 40%
- 彻底消除了竞态条件
