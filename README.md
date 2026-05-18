# c盘清理大师

`c盘清理大师` 是一个面向 Codex / 兼容 Skill 工作流代理的 Windows 磁盘增长排查与清理 skill。它不是“直接乱删文件”的脚本，而是一套偏安全的排查流程：

- 先看 C 盘当前占用
- 再做目录体积树
- 再看最近 3-7 天的增长来源
- 再按文件类型聚类
- 再做进程 / 配置关联和根因分析
- 最后按风险分级给出清理建议

它特别适合这种场景：

- “为什么 C 盘突然又快满了？”
- “最近几天是谁在疯狂写缓存？”
- “哪些东西可以清，哪些别乱碰？”
- “清掉之后会不会又长回来？”

## 特点

- 面向 Windows
- 强调根因分析，不只看大文件
- 优先使用回收站删除
- 默认拒绝直接递归删除盘根和受保护系统目录
- 适合排查浏览器缓存、扩展数据库、开发缓存、日志、崩溃转储、更新残留

## 仓库内容

- [SKILL.md](./SKILL.md)
  Skill 主体说明和完整 workflow。
- [agents/openai.yaml](./agents/openai.yaml)
  展示名称和默认提示词。
- [scripts/analyze_disk_growth.ps1](./scripts/analyze_disk_growth.ps1)
  PowerShell 分析脚本，用于目录体积树、近几天增长排行、文件类型聚类。
- [references/cleanup-policy.md](./references/cleanup-policy.md)
  风险分级参考。
- [assets/cleanup-report-template.md](./assets/cleanup-report-template.md)
  输出报告模板。

## 环境要求

- Windows
- PowerShell
- 允许读取目标目录
- 允许查看运行中的进程

不依赖额外 Python 包或 Node 包。

## 安装方式

如果你想把它作为本地 skill 使用，把整个目录放到你的 skills 目录下即可。

## 快速安装

### 方式 1：直接下载仓库后复制

把仓库里的 `c-drive-cleanup-master` 目录放到你的 skill 根目录：

```text
~/.codex/skills/c-drive-cleanup-master/
```

确认目录里至少有这些文件：

```text
c-drive-cleanup-master/
├─ SKILL.md
├─ agents/openai.yaml
├─ scripts/analyze_disk_growth.ps1
├─ references/cleanup-policy.md
└─ assets/cleanup-report-template.md
```

### 方式 2：Git 克隆安装

```bash
git clone https://github.com/1265615/c-drive-cleanup-master.git
```

然后把整个目录移动到你的 skill 根目录下。

常见位置示例：

- Codex: `~/.codex/skills/`
- 其他兼容 Skill 的环境：放到对应的 skills 根目录

安装后目录结构应类似：

```text
~/.codex/skills/
└─ c-drive-cleanup-master/
   ├─ SKILL.md
   ├─ agents/
   ├─ scripts/
   ├─ references/
   └─ assets/
```

## 使用方式

直接在代理里提出这类请求即可：

```text
看下最近 C 盘为什么又激增了
```

```text
帮我分析 Windows C 盘空间突然变少的原因
```

```text
找出最近 7 天增长最多的目录，并按风险分级告诉我哪些能清
```

```text
先不要删，先做根因分析
```

```text
只清理低风险缓存，优先回收站
```

## 在 Codex 里怎么触发

只要你的环境能发现这个 skill，正常提问就可以触发，不需要手动执行脚本。

推荐触发语句：

- `看下最近 C 盘为什么又激增了`
- `分析一下 Windows C 盘最近 7 天的增长来源`
- `先做根因分析，再按风险分级告诉我怎么清`
- `只清理低风险缓存，不要动系统目录`

## 单独运行分析脚本

如果你想先看脚本输出，也可以手动运行：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\analyze_disk_growth.ps1 -BasePath 'C:\Users\你的用户名\AppData' -Days 7 -Top 20
```

常用参数：

- `-BasePath`
  指定要分析的目录
- `-Days`
  指定最近几天增长窗口
- `-Top`
  指定输出前多少项

示例：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\analyze_disk_growth.ps1 -BasePath 'C:\Users\hh' -Days 5 -Top 15
```

## 推荐工作流

1. 先跑容量与目录体积树
2. 再看最近 3-7 天增长
3. 再做文件类型聚类
4. 再把热点路径和进程 / 配置关联起来
5. 最后输出：
什么涨了、为什么涨、会不会再长、怎么防复发、哪些可以安全清理

## 适合清理的典型对象

- `NVIDIA\\DXCache`
- `D3DSCache`
- `npm-cache`
- 浏览器 `Service Worker`
- 浏览器 `Code Cache`
- 扩展活动数据库
- 崩溃转储
- 老旧 updater 残留

## 不建议直接硬删的对象

- `C:\\$WINDOWS.~BT`
- `C:\\Windows`
- `C:\\Program Files`
- `C:\\ProgramData`
- `AppData\\Local\\Packages`
- 用户文档、下载、项目仓库

## 注意

- 这个 skill 的核心不是“谁大删谁”，而是“先定位增长来源，再按风险清理”。
- 某些缓存可以安全删除，但会在应用下次启动时重新生成。
- 如果一个目录删完立刻又长回来，优先排查后台进程、扩展、启动增强或日志循环。
