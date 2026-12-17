#!/usr/bin/env bash
set -euo pipefail

# Build Antigravity, Cursor, and Codex adapter artifacts under dist/
# from the single source of truth in rules/, commands/, skills/, and templates/.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

python3 - "$REPO_ROOT" <<'PY'
import json
import os
import re
import shutil
import sys
from pathlib import Path

repo_root = Path(sys.argv[1])
dist_root = repo_root / "dist"

if dist_root.exists():
    shutil.rmtree(dist_root)

def split_frontmatter(text: str):
    m = re.match(r"^---\n(.*?)\n---\n?(.*)$", text, re.S)
    if not m:
        return {}, text
    raw_fm, body = m.group(1), m.group(2).lstrip("\n")
    meta = {}
    current_key = None
    for line in raw_fm.splitlines():
        if not line.strip():
            continue
        if re.match(r"^\s*-\s+", line) and current_key:
            val = re.sub(r"^\s*-\s+", "", line).strip().strip('"').strip("'")
            meta.setdefault(current_key, []).append(val)
        elif ":" in line:
            k, v = line.split(":", 1)
            k = k.strip()
            v = v.strip()
            if not v:
                current_key = k
                meta[k] = []
            else:
                current_key = None
                meta[k] = v.strip('"').strip("'")
    return meta, body

def extract_heading(body: str, fallback: str) -> str:
    for line in body.splitlines():
        if line.startswith("# "):
            return line[2:].strip()
    return fallback

def write_text(path: Path, content: str):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")

def write_openai_yaml(path: Path, display_name: str, short_desc: str, default_prompt: str):
    def esc(s: str) -> str:
        return s.replace("\\", "\\\\").replace('"', '\\"')
    content = (
        "interface:\n"
        f'  display_name: "{esc(display_name)}"\n'
        f'  short_description: "{esc(short_desc)}"\n'
        f'  default_prompt: "{esc(default_prompt)}"\n'
    )
    write_text(path, content)

# 1. Flatten global rules into shared AGENTS.md content
global_rule_files = sorted((repo_root / "rules" / "global").glob("*.md"))
scoped_rule_files = sorted((repo_root / "rules" / "scoped").glob("*.md"))
command_files = sorted((repo_root / "commands").glob("*.md"))
skill_dirs = sorted([p for p in (repo_root / "skills").iterdir() if p.is_dir() and (p / "SKILL.md").is_file()])

flattened_sections = [
    "<!-- Auto-generated from rules/global/*.md by scripts/build-adapters.sh. Do not edit directly. -->",
    "",
    "# 全局约束",
    "",
]
for rf in global_rule_files:
    _, body = split_frontmatter(rf.read_text(encoding="utf-8"))
    # Demote top-level heading (# -> ##, ## -> ###) so all rules nest cleanly under # 全局约束
    demoted_lines = []
    in_code = False
    for line in body.splitlines():
        if line.strip().startswith("```"):
            in_code = not in_code
        if not in_code and re.match(r"^#{1,5}\s+", line):
            line = "#" + line
        demoted_lines.append(line)
    flattened_sections.append("\n".join(demoted_lines).strip())
    flattened_sections.append("")

flattened_agents_md = "\n".join(flattened_sections).rstrip() + "\n"

def expand_glob_pattern(pattern: str):
    m = re.search(r"\{([^{}]+)\}", pattern)
    if not m:
        return [pattern]
    prefix = pattern[: m.start()]
    suffix = pattern[m.end() :]
    out = []
    for part in m.group(1).split(","):
        out.extend(expand_glob_pattern(prefix + part.strip() + suffix))
    return out

def format_agy_globs(globs_val) -> str:
    raw_items = globs_val if isinstance(globs_val, list) else [x.strip() for x in str(globs_val).split(",")]
    normalized = []
    for item in raw_items:
        item = item.strip()
        if not item:
            continue
        for expanded in expand_glob_pattern(item):
            if not expanded.startswith(("**/", "/", "*")):
                expanded = f"**/{expanded}"
            normalized.append(expanded)
    return ", ".join(normalized)

def render_agy_rule(meta: dict, body: str) -> str:
    fm_lines = ["---"]
    always_apply = str(meta.get("alwaysApply", "false")).lower() == "true"
    globs_val = meta.get("globs")
    desc = meta.get("description", "").strip()

    if always_apply:
        fm_lines.append("trigger: always_on")
    elif globs_val:
        fm_lines.append("trigger: glob")
        fm_lines.append(f"globs: {format_agy_globs(globs_val)}")
    elif desc:
        fm_lines.append("trigger: model_decision")
    else:
        fm_lines.append("trigger: manual")

    if desc:
        fm_lines.append(f"description: {desc}")
    fm_lines.append("---")
    return "\n".join(fm_lines) + "\n\n" + body.rstrip() + "\n"

def render_command_as_skill(cf: Path, target_dir: Path, repo_root: Path):
    meta, body = split_frontmatter(cf.read_text(encoding="utf-8"))
    name = meta.get("name", cf.stem)
    desc = meta.get("description", extract_heading(body, name))
    display = extract_heading(body, name)

    # Inline templates for design-plan so the generated skill is self-contained
    if name == "design-plan" and (repo_root / "templates" / "design-plan").is_dir():
        shutil.copytree(repo_root / "templates" / "design-plan", target_dir / "references")
        body = body.replace("templates/design-plan/", "references/")

    skill_md = f"---\nname: {name}\ndescription: {desc}\n---\n\n{body.rstrip()}\n"
    write_text(target_dir / "SKILL.md", skill_md)
    return name, desc, display

# 2. Build Antigravity outputs (native trigger rules + unified skills + plugin)
ag_root = dist_root / "antigravity"
for rf in global_rule_files:
    meta, body = split_frontmatter(rf.read_text(encoding="utf-8"))
    write_text(ag_root / "rules" / rf.name, render_agy_rule(meta, body))
for rf in scoped_rule_files:
    meta, body = split_frontmatter(rf.read_text(encoding="utf-8"))
    write_text(ag_root / "scoped-rules" / rf.name, render_agy_rule(meta, body))
for sd in skill_dirs:
    shutil.copytree(sd, ag_root / "skills" / sd.name)
for cf in command_files:
    meta, _ = split_frontmatter(cf.read_text(encoding="utf-8"))
    cmd_name = meta.get("name", cf.stem)
    render_command_as_skill(cf, ag_root / "skills" / cmd_name, repo_root)

# Antigravity plugin bundle
ag_plugin = ag_root / "plugin"
write_text(
    ag_plugin / "plugin.json",
    json.dumps(
        {
            "name": "antarx-dev-skills",
            "repository": "https://github.com/gawainx/antarx-dev-skills",
        },
        ensure_ascii=False,
        indent=2,
    )
    + "\n",
)
write_text(ag_plugin / "rules" / "AGENTS.md", flattened_agents_md)
shutil.copytree(ag_root / "skills", ag_plugin / "skills")

# 3. Build Cursor outputs (.mdc rules + .cursor/commands + native skills)
cursor_rules_dir = dist_root / "cursor" / "rules"
cursor_cmds_dir = dist_root / "cursor" / "commands"
cursor_skills_dir = dist_root / "cursor" / "skills"
cursor_rules_dir.mkdir(parents=True, exist_ok=True)
cursor_cmds_dir.mkdir(parents=True, exist_ok=True)
cursor_skills_dir.mkdir(parents=True, exist_ok=True)

for rf in global_rule_files + scoped_rule_files:
    meta, body = split_frontmatter(rf.read_text(encoding="utf-8"))
    fm_lines = ["---"]
    if "description" in meta:
        fm_lines.append(f'description: "{meta["description"]}"')
    if "globs" in meta and meta["globs"]:
        globs_val = meta["globs"]
        if isinstance(globs_val, list):
            fm_lines.append(f'globs: {", ".join(globs_val)}')
        else:
            fm_lines.append(f"globs: {globs_val}")
    always_apply = str(meta.get("alwaysApply", "false")).lower()
    fm_lines.append(f"alwaysApply: {always_apply}")
    fm_lines.append("---")
    write_text(cursor_rules_dir / f"{rf.stem}.mdc", "\n".join(fm_lines) + "\n\n" + body.rstrip() + "\n")

for cf in command_files:
    shutil.copy2(cf, cursor_cmds_dir / cf.name)

for sd in skill_dirs:
    shutil.copytree(sd, cursor_skills_dir / sd.name)

# 4. Build Codex outputs (AGENTS.md + unified skills/ compat layer)
codex_root = dist_root / "codex"
codex_skills = codex_root / "skills"
write_text(codex_root / "AGENTS.md", flattened_agents_md)

# 4a. Copy native skills
for sd in skill_dirs:
    shutil.copytree(sd, codex_skills / sd.name)

# 4b. Wrap commands as Codex skills
for cf in command_files:
    meta, _ = split_frontmatter(cf.read_text(encoding="utf-8"))
    cmd_name = meta.get("name", cf.stem)
    name, desc, display = render_command_as_skill(cf, codex_skills / cmd_name, repo_root)
    write_openai_yaml(
        codex_skills / name / "agents" / "openai.yaml",
        display,
        desc[:80],
        f"请使用 ${name} 执行该工作流。",
    )

# 4c. Wrap scoped rules as on-demand Codex skills (prefixed with rule-)
for rf in scoped_rule_files:
    meta, body = split_frontmatter(rf.read_text(encoding="utf-8"))
    name = f"rule-{rf.stem}"
    desc = meta.get("description", extract_heading(body, name))
    display = f"规则：{extract_heading(body, rf.stem)}"
    target_dir = codex_skills / name
    skill_md = f"---\nname: {name}\ndescription: {desc}\n---\n\n{body.rstrip()}\n"
    write_text(target_dir / "SKILL.md", skill_md)
    write_openai_yaml(
        target_dir / "agents" / "openai.yaml",
        display,
        desc[:80],
        f"请严格遵守 ${name} 中的工程规范。",
    )

print(
    f"[build] generated dist/: "
    f"global_rules={len(global_rule_files)}, "
    f"scoped_rules={len(scoped_rule_files)}, "
    f"commands={len(command_files)}, "
    f"skills={len(skill_dirs)}"
)
PY
