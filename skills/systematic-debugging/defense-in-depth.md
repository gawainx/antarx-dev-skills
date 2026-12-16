# 纵深防御校验（Defense-in-Depth Validation）

## 概览

修一个由非法数据引发的 bug 时，只在一个地方加校验看起来好像够了。但只要换一条调用路径、做一次重构或者在测试里加了 mock，这唯一一道防线就会被绕过去。

**核心原则：** 在数据流经的每一层都加上校验，从结构上让这类 bug 没法发生。

## 为什么要多层校验

单层校验只是“修掉了这次 bug”；多层校验则是“让这个 bug 以后再也出不来”。

不同层级拦住的问题不一样：
- 入口校验拦住绝大多数明显错误
- 业务逻辑层拦住边界情况
- 环境守卫拦住特定上下文里的危险操作
- 调试埋点在前面几层都没拦住时留下取证线索

## 四层防线

### 第 1 层：入口参数校验
**目标：** 在 API 边界直接拒掉明显非法的输入。

```typescript
function createProject(name: string, workingDirectory: string) {
  if (!workingDirectory || workingDirectory.trim() === '') {
    throw new Error('workingDirectory cannot be empty');
  }
  if (!existsSync(workingDirectory)) {
    throw new Error(`workingDirectory does not exist: ${workingDirectory}`);
  }
  if (!statSync(workingDirectory).isDirectory()) {
    throw new Error(`workingDirectory is not a directory: ${workingDirectory}`);
  }
  // ... 继续执行
}
```

### 第 2 层：业务逻辑校验
**目标：** 确保数据对当前业务操作本身是合理的。

```typescript
function initializeWorkspace(projectDir: string, sessionId: string) {
  if (!projectDir) {
    throw new Error('projectDir required for workspace initialization');
  }
  // ... 继续执行
}
```

### 第 3 层：环境守卫
**目标：** 在特定运行环境下禁止危险操作。

```typescript
async function gitInit(directory: string) {
  // 测试环境下，拒绝在临时目录之外执行 git init
  if (process.env.NODE_ENV === 'test') {
    const normalized = normalize(resolve(directory));
    const tmpDir = normalize(resolve(tmpdir()));

    if (!normalized.startsWith(tmpDir)) {
      throw new Error(
        `Refusing git init outside temp dir during tests: ${directory}`
      );
    }
  }
  // ... 继续执行
}
```

### 第 4 层：调试埋点
**目标：** 出问题时保留调用栈和上下文，方便事后追溯。

```typescript
async function gitInit(directory: string) {
  const stack = new Error().stack;
  logger.debug('About to git init', {
    directory,
    cwd: process.cwd(),
    stack,
  });
  // ... 继续执行
}
```

## 落地步骤

发现一个非法数据导致的 bug 后：

1. **顺藤摸瓜查数据流**：坏数据是从哪产生的？最后流到哪用了？
2. **标出所有经过的关卡**：列出数据流经的每一层。
3. **逐层补上校验**：入口、业务逻辑、环境守卫、调试埋点。
4. **逐层验证**：故意绕过第 1 层，确认第 2 层照样能拦住。

## 真实案例

Bug：`projectDir` 为空字符串，导致测试直接在源码目录里跑了 `git init`。

**数据流：**
1. 测试初始化阶段 → 得到空字符串
2. `Project.create(name, '')`
3. `WorkspaceManager.createWorkspace('')`
4. `git init` 落在 `process.cwd()` 里执行

**补上的四层防线：**
- 第 1 层：`Project.create()` 校验目录非空、存在且可写
- 第 2 层：`WorkspaceManager` 校验 `projectDir` 非空
- 第 3 层：`WorktreeManager` 在测试环境下拒绝向 tmpdir 之外执行 `git init`
- 第 4 层：执行 `git init` 前打印调用栈日志

**结果：** 全部 1847 个测试通过，该 bug 再也无法复现。

## 关键体会

测试过程中，四层防线缺一不可，每一层都抓到了别的层漏掉的问题：
- 不同的调用路径绕过了入口校验
- Mock 绕过了业务逻辑校验
- 跨平台边界情况靠环境守卫兜住了
- 调试日志暴露了结构上的误用

**不要只在一个地方加校验就收工**，在数据经过的每一层都把好关。
