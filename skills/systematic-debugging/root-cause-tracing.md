# 根因回溯（Root Cause Tracing）

## 概览

很多 bug 的报错点藏在调用栈很深的地方（比如在错误目录里跑了 `git init`、文件写错了位置、数据库打开了错的路径）。人的直觉往往是在报错的地方直接打补丁，但那只是治标不治本。

**核心原则：** 沿着调用链一路往回追，直到找到最初的源头，然后在源头修复。

## 什么时候用

```dot
digraph when_to_use {
    "报错出现在调用栈深处？" [shape=diamond];
    "能往回追踪调用链？" [shape=diamond];
    "在症状点修复" [shape=box];
    "一路追到最初触发点" [shape=box];
    "更好：顺手补上纵深防御校验" [shape=box];

    "报错出现在调用栈深处？" -> "能往回追踪调用链？" [label="是"];
    "能往回追踪调用链？" -> "一路追到最初触发点" [label="是"];
    "能往回追踪调用链？" -> "在症状点修复" [label="否（断链）"];
    "一路追到最初触发点" -> "更好：顺手补上纵深防御校验";
}
```

**适用场景：**
- 报错发生在执行链路深处，而不是入口。
- 调用栈很长。
- 不清楚非法数据最初是从哪传进来的。
- 需要定位到底是哪个测试或哪段代码触发了污染。

## 回溯步骤

### 1. 观察症状
```
Error: git init failed in /Users/jesse/project/packages/core
```

### 2. 找到直接触发点
**哪行代码直接导致了这个报错？**
```typescript
await execFileAsync('git', ['init'], { cwd: projectDir });
```

### 3. 追问：是谁调了它？
```typescript
WorktreeManager.createSessionWorktree(projectDir, sessionId)
  → 由 Session.initializeWorkspace() 调用
  → 由 Session.create() 调用
  → 由测试里的 Project.create() 调用
```

### 4. 继续往上查传参
**传进来的是什么值？**
- `projectDir = ''`（空字符串！）
- 空字符串作为 `cwd` 会回退成 `process.cwd()`
- 而 `process.cwd()` 正好是源码目录！

### 5. 找到最初源头
**空字符串是怎么来的？**
```typescript
const context = setupCoreTest(); // 返回 { tempDir: '' }
Project.create('name', context.tempDir); // 在 beforeEach 之前就读了它！
```

## 埋点抓调用栈

肉眼追不动时，在危险操作之前打调用栈：

```typescript
// 在出问题的操作之前埋点
async function gitInit(directory: string) {
  const stack = new Error().stack;
  console.error('DEBUG git init:', {
    directory,
    cwd: process.cwd(),
    nodeEnv: process.env.NODE_ENV,
    stack,
  });

  await execFileAsync('git', ['init'], { cwd: directory });
}
```

**注意：** 测试里用 `console.error()`，别用 logger（测试环境里 logger 经常被静默吞掉）。

**运行并过滤输出：**
```bash
npm test 2>&1 | grep 'DEBUG git init'
```

**看调用栈重点看什么：**
- 找测试文件名
- 找触发调用的具体行号
- 找规律（是不是同一个测试？是不是同一个参数？）

## 定位哪个测试造成了状态污染

如果跑测试时冒出了不该出现的文件或状态，但不知道是哪个测试干的，可以用同目录下的二分排查脚本 `find-polluter.sh`：

```bash
./find-polluter.sh '.git' 'src/**/*.test.ts'
```

它会逐个跑测试，抓到第一个产生污染的测试就停。具体用法见脚本注释。

## 真实案例：空 `projectDir`

**症状：** 源码目录 `packages/core/` 里莫名多出了一个 `.git`。

**回溯链路：**
1. `git init` 在 `process.cwd()` 里执行 ← 因为 `cwd` 是空字符串
2. `WorktreeManager` 收到了空的 `projectDir`
3. `Session.create()` 传了空字符串
4. 测试在 `beforeEach` 执行前就读取了 `context.tempDir`
5. `setupCoreTest()` 初始返回 `{ tempDir: '' }`

**根因：** 顶层变量初始化时过早读取了还没赋值的空字段。

**修复：** 把 `tempDir` 改成 getter，如果在 `beforeEach` 之前访问直接抛错。

**同时补上纵深防御：**
- 第 1 层：`Project.create()` 校验目录合法性
- 第 2 层：`WorkspaceManager` 校验非空
- 第 3 层：`NODE_ENV` 守卫禁止在 `tmpdir` 外执行 `git init`
- 第 4 层：`git init` 前打印调用栈日志

## 核心原则

```dot
digraph principle {
    "找到直接原因" [shape=ellipse];
    "还能往上追一层？" [shape=diamond];
    "继续往回追" [shape=box];
    "到源头了吗？" [shape=diamond];
    "在源头修复" [shape=box];
    "在每一层补上校验" [shape=box];
    "bug 无法再发生" [shape=doublecircle];
    "绝不只在症状点打补丁" [shape=octagon, style=filled, fillcolor=red, fontcolor=white];

    "找到直接原因" -> "还能往上追一层？";
    "还能往上追一层？" -> "继续往回追" [label="是"];
    "还能往上追一层？" -> "绝不只在症状点打补丁" [label="否"];
    "继续往回追" -> "到源头了吗？";
    "到源头了吗？" -> "继续往回追" [label="否，继续追"];
    "到源头了吗？" -> "在源头修复" [label="是"];
    "在源头修复" -> "在每一层补上校验";
    "在每一层补上校验" -> "bug 无法再发生";
}
```

**绝不要只在报错的地方随手打补丁**，一定要往回追到最初的触发源头。

## 抓调用栈的实用技巧

- **测试里用 `console.error()`**：别用 logger，容易被吞掉。
- **在操作执行前打日志**：别等报错后再打，那时现场可能已经变了。
- **带上关键上下文**：目录、cwd、环境变量、时间戳。
- **用 `new Error().stack` 抓完整调用链**。

## 真实收益

来自一次实际排障（2025-10-03）：
- 顺着调用链回溯 5 层找到根因
- 在源头修复（getter 校验）
- 补齐 4 层防线
- 1847 个测试全部通过，零污染
