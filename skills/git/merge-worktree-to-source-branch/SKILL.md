---
name: merge-worktree-to-source-branch
description: 当用户要求把临时 worktree 的改动合并回源分支、根分支或主代码目录时使用。自动集成只支持对「未被任何 worktree 检出」的目标分支执行 fast-forward 引用更新。
---

# 将 Worktree 合并回源分支

## 操作红线

不要在任何现有 worktree 里切分支。自动集成只允许用 `git fetch . <source-branch>:<target-branch>` 对目标分支做 fast-forward 更新——不做 merge、不 rebase、不 force、不新建 worktree、也不 push。一旦不满足这个条件，直接说明卡在哪里，并给出手工操作步骤；绝不要绕过 Git 对已检出分支的保护机制。

## 检查与执行步骤

1. 按顺序执行 `git worktree list --porcelain`、`git status --short --branch` 和 `git branch --show-current`，确认当前的临时 worktree、源分支、目标分支和实际代码目录。目标分支不明确就问用户，不要瞎猜主分支名字。
2. 确认源 worktree 工作区干净，并用 `git rev-parse --verify refs/heads/<branch>` 核实源分支和目标分支都存在。不能把分支合并到它自己。如果两个分支已经指向同一个 commit，直接告知无需更新。
3. 查看 worktree 列表，确认有没有任何 worktree（包括当前这个）正检出着目标分支。如果有，立刻停止自动集成，并指出是哪个目录占着它；绝不要用 `--update-head-ok` 或直接改 ref 的方式硬绕过去。
4. 用 `git merge-base --is-ancestor <target-branch> <source-branch>` 检查能不能 fast-forward。如果不能，停止自动集成，并说明需要手工合并。
5. 执行前先交代清楚源路径、源分支、目标分支，以及本次只更新分支引用（ref）。动手前一刻再复查一遍分支占用情况和 commit 位置，如果状态变了就重新评估。
6. 执行 `git fetch . <source-branch>:<target-branch>`。如果失败，查清原因；绝不要加 force 或其他绕过参数重试。
7. 用 `git rev-parse` 确认两个分支现在指向同一个 commit，并检查当前 worktree 状态。如实汇报实际更新的内容——不要把“更新了分支引用”说成“刷新了其他目录里的文件”。

## 手工处理指引

如果目标分支正被某个 worktree 检出，给出进入该目录、检查状态、合并源分支的命令供用户审核，但不要替用户执行。能 fast-forward 时建议用 `git merge --ff-only <source-branch>`；如果两个分支已经分叉，说明需要普通 merge 并可能要解冲突。

如果目标分支没被检出、但已经和源分支分叉，可以给用户提供手工方案：新建一个目标分支的 worktree，在里面做合并。建 worktree、切分支、解冲突和 push 都不属于本技能的自动后续操作。
