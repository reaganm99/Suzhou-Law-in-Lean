# 苏州市地方性法规形式化 · Suzhou Law in Lean

**首个系统整理并逐条形式化苏州市地方性法规的开源项目**

一条法规适用于谁？哪些条件必须同时满足？什么情况下可以适用例外？这些问题关系到一项规定在实践中会产生怎样的法律效果。

本项目用 Lean 把苏州市地方性法规中的权利、义务、禁止、授权及其适用条件写成计算机可以检查的规则。每条规则都与中文原文放在一起，读者可以沿着条号查阅法源，核对条文如何被理解，再检验从这些条件能否推出相应结论。

[逐件目录](#逐件目录) · [中文底本](corpus.json) · [法源与版本核对](版本核对.md) · [逐条源码](Suzhou/) · [运行与核验](#运行与核验) · [七组问题与证明](#七组问题与证明)

## 什么是法律形式化

法律以自然语言表达。读者理解一句话时，往往会联系前文、适用范围以及相关的定义和例外。要让计算机检查这段推理，就需要把这些联系明确写出来。**把条文中的条件、行为和法律后果，以及它们之间的逻辑关系写成精确规则，就是这里所说的形式化。**

形式化也让解释过程更容易讨论。两位读者得出不同结论时，可以逐项核对彼此采用的条文版本、对事实的认定和对文字的理解，找出分歧究竟发生在哪一步。

## 为什么使用 Lean

[Lean](https://lean-lang.org/) 是一种开源编程语言，也是一种帮助人检查数学证明的工具。人把前提、定义和推理步骤写下来，Lean 逐步检查结论能否从给定的前提推出。数学家已经用 Lean 核验了[多项式 Freiman–Ruzsa 猜想](https://reservoir.lean-lang.org/@teorth/PFR)和[凯勒猜想](https://drops.dagstuhl.de/entities/document/10.4230/LIPIcs.ITP.2026.26)等数学问题的证明。

把这一方法用于法律，需要分别回答两个问题。**规则是否忠实表达了法条？推理是否符合写下的规则？** 前一个问题需要读者核对法源，结合上下文作出判断。后一个问题可以交给 Lean 严格检查。保留原文、规则和检查过程，让两方面的工作都能被他人复核。

## 学术研究与社区工作

我们希望为学者、社区工作者和相关部门查阅、理解和讨论地方性法规提供帮助。

学者可以对照法条原文与形式化规则，研究对同一条文的不同解释如何影响推理结果。社区工作者和相关部门可以从居民关心的问题出发，查阅相关规定，梳理适用条件和例外，分清哪些问题已有明确规定，哪些还需要补充事实或进一步解释。

欢迎大家围绕同一条文提出不同理解，说明各自的依据，一起探讨规则怎样表达才能更准确地反映原意。

## 收录范围

本库收录苏州市地方性法规和具有独立规范内容的法规性决定，不包括江苏省级法规、市政府规章及行政规范性文件。

| 目录 | 文本数量 | 条文及编号项目 |
|---|---:|---:|
| [主目录](Suzhou.lean) | 73 件 | 2,937 |
| [效力待核的《苏州市残疾人保障条例》](Suzhou/苏州市残疾人保障条例.lean) | 1 件 | 42 |
| **合计** | **74 件** | **2,979** |

统计按同一法规收录一个文本计算，修改决定已并入相应正文。全民阅读决定按其 18 个编号项目计入。目录依据公开法源整理，可能仍有遗漏。[版本核对记录](版本核对.md)列出核对日期、修订沿革、废止依据、校勘差异和待核事项。

## 如何阅读这个仓库

**查阅法规无需安装软件。** 点击[逐件目录](#逐件目录)中的链接，即可打开对应文件。搜索中文条号可找到原文。紧接原文的 `art` 加数字是该条的 Lean 定义。目录右侧提供国家法律法规数据库和校勘来源的链接。

每条规定可以拆成多项规则。[核心定义](Suzhou/Core.lean)按以下顺序记录各项内容。

| 字段 | 含义 |
|---|---|
| `mode` | 规定的性质，包括义务、禁止、许可、权利、职责、定义和适用范围等 |
| `actor` | 主体或受规范的对象，空白表示需要结合上下文确认 |
| `given` | 规则适用所需的条件，以及条件之间的逻辑关系 |
| `exceptIf` | 可以排除本项规则适用的例外 |
| `content` | 所要求、允许或禁止的行为，或规定的其他内容 |
| `limits` | 从条文中提取的数值、单位和比较方式 |

[中文底本](corpus.json)保存每件法规的条号、制定机关、国家库标识、沿革和来源。全部 2,979 个编号单元均有对应的 Lean 定义。含决定引言在内，按当前拆分方式共得到 9,338 条规则记录，其中 741 条保留为陈述（`.statement`）。同一法条可以同时包含陈述和可计算的规则。

### 进一步细化的模型

逐条文件采用统一结构，由脚本生成并对部分条款作了校正。以下三个独立模型进一步区分了主体、行为、时间和其他事实，并附有针对边界条件的测试。

| 模型 | 涉及条文 | 重点 |
|---|---|---|
| [禁止开山采石](Suzhou/Quarry.lean) | 《苏州市禁止开山采石条例》全部 14 条 | 关闭期限、整治责任、违法所得能否计算及罚款范围 |
| [节约用水](Suzhou/Water.lean) | 第 30、31 条及适用条件 | 建设项目用地面积、设施配建要求、用水优先顺序和例外 |
| [人工智能产业发展和应用促进](Suzhou/AI.lean) | 第 2 条、第 57 至 61 条 | 适用范围、个人信息保护、算法公示和信息标识 |

### 如何理解检查结果

使用者须先确定适用的法规版本、地域、主体和事项，再提供事实。对已编码的条件，`Rule.trigger` 区分三种结果。

| 返回值 | 含义 |
|---|---|
| `some true` | 当前规则的适用条件成立，已排除所列例外 |
| `some false` | 适用条件不成立，或所列例外成立。仅凭这一结果不能推出行为获准 |
| `none` | 缺少足以作出判断的信息，结论保留为未知 |

`Bound.check` 按单位和精确分数检查数值限制。各项限制的适用对象、计算基数和期限起算点仍须依据条文确定。`Rule.denote` 由调用者解释规则对应的法律关系。`Rule.complied` 只检查已经触发的义务和禁止。

**编译通过不代表法律解释已经得到确认。** 自动拆分可能误判主体、条件范围、跨款指代或列举项。部分概念保留为需要外部判断的中文表达。独立模型与逐条文件之间尚未证明等价。项目已对部分条文进行交叉核验，尚未开展全库规范冲突分析。涉及实际法律适用时，请核对正式公布的有效文本。

## 运行与核验

项目使用 Lean 4.24.0 和标准库。复核中文底本和生成文件还需要 Python 3.9 或更新版本，无需安装第三方 Python 包。安装 Lean 工具链后，在终端运行下列命令。

```sh
git clone https://github.com/reaganm99/Suzhou-Law-in-Lean.git
cd Suzhou-Law-in-Lean
lake build
python3 -B generate.py --check
```

- `lake build` 编译[总入口](Suzhou.lean)及全部模块，执行 130 个 `example` 或 `#guard` 检查，并核验下文七组问题的 [Lean 证明](Suzhou/Checks.lean)。
- `python3 -B generate.py --check` 在内存中重建逐条文件与总入口，核对条号、正文摘要、规则是否为空以及文件内容是否一致。此命令不会改写源文件。

## 七组问题与证明

我们把条文中的条件逐一写进 Lean，证明了哪些条件会改变判断。下面七组问题都附有法条和证明。每项结论都以所列事实和读法为前提，法律适用仍需结合正式文本。省级法规和配套文件仅作对照。

### 1. 供水管直径恰好 100 毫米，保护范围怎么算？

按[“以上”和“以下”都含本数](https://www.samr.gov.cn/fgs/zfjd/art/2023/art_6e7ad21c6e9243e69b41dee1108d4f73.html)的读法，[《苏州市供水条例》第24条第1款第3、4项](https://www.suzhou.gov.cn/szsrmzf/gbdfxfg/202101/beb8ccb375834edf8729e9df73e0b140.shtml)的管径条件**只在 100 毫米处重叠**。若无特别规定，距中心线 75 厘米的点，按每侧 1 米算在范围内，按每侧 0.5 米算在范围外。应当采用哪一档？[查看证明](Suzhou/Checks.lean#L74-L105)

### 2. 小区补充维修资金，50% 按哪笔钱算？

[《苏州市住宅区物业管理条例》第54、84条](https://www.jsrd.gov.cn/qwfb/d_sjfg/202112/t20211209_1191602.shtml)涉及公共收益的定义和用途。假设主要用于补充维修资金，扣除成本后的公共收益为 10 万元，另有 2 万元必要支出。当年补充 4.5 万元，按公共收益算是 **45%**，按扣支后余额算是 **56.25%**。补充金额从 4 万元起、不到 5 万元时，两种算法对是否达标的判断都相反。[查看证明](Suzhou/Checks.lean#L111-L140)

### 3. 污水处理厂改建，暂不具备条件时还要配建再生水利用系统吗？

以 2026 年 9 月 1 日的文本为准。对日处理能力和设计日处理能力均为 6 万立方米的城镇污水处理厂，[《排水管理条例》第9条](https://www.jsrd.gov.cn/qwfb/d_sjfg/201412/t20141201_1191393.shtml)列明改建时应当配建，[《节约用水条例》第28条](https://www.jsrd.gov.cn/qwfb/d_sjfg/202608/t20260812_1351068.shtml)对改扩建还要求具备条件。两条的判断恰在**不具备条件**时分开。仅凭第28条未触发，能否免除第9条的义务？[查看证明及现有模型的误译](Suzhou/Checks.lean#L142-L178)

### 4. 临街和临河建筑物的屋顶，适用的责任条款相同吗？

在重点地区堆放有碍市容的物品，[市条例第18条](https://www.suzhou.gov.cn/szsrmzf/gbdfxfg/202402/7741a77a63d04a259a33dc3433c9bfbe.shtml)同时涉及临街和临河建筑物。对只临街的建筑物，阳台和窗外可在[省条例第63条第1项](https://www.jsrd.gov.cn/qwfb/sjfg/202608/t20260811_1350834.shtml)找到对应规定，屋顶却未列入该项或市条例第46条。市条例第45条规定，法律、法规已有处罚规定的，依其规定处理。那么，临街屋顶的责任依据在哪里？[查看证明](Suzhou/Checks.lean#L180-L206)

另据[临河事项的裁量基准](https://www.suzhou.gov.cn/szsrmzf/gbzfgfxwj/202407/570e8e8339304072b07643edf4bd9223.shtml)，单位逾期不改且属第二次及以上时，若“以上”“以下”都含本数，**恰好 3 处**会同时进入两档。两档金额仅在 1,000 元相交，不能据此推定实际罚款金额。[查看证明](Suzhou/Checks.lean#L207-L219)

### 5. 生态补偿“逐年申报”，每年都要重新交材料吗？

把[《苏州市生态补偿条例》第12条](https://www.suzhou.gov.cn/szsrmzf/gbdfxfg/202208/7e895fc985e74a7ca0e6239e27fa98c1.shtml)与[实施细则第4、10条](https://www.suzhou.gov.cn/szsrmzf/gbzfgfxwj/202207/4f7948c9e7324087beec1142764e707f.shtml)合起来看，**年度审核和重新申报是两件事**。以市区内符合补偿条件的水稻田和重要湿地为例，次年补偿范围、对象、标准等均未变化时，水稻田仍须重新申报，重要湿地则无需重报，由市财政部门根据有关部门的审核意见审定、汇总。[查看证明](Suzhou/Checks.lean#L221-L241)

### 6. 网约车聚合平台已处置、未报告，模型为什么漏判？

[《客运出租汽车管理条例》第21、39条](https://www.jsrd.gov.cn/qwfb/d_sjfg/202601/t20260127_1305117.shtml)规定，平台发现相应情形后，处置和报告缺一项就涉及责令限期改正。**现有模型把“或者”译成了“并且”**，恰好漏掉只做了一项的两种情况。[《道路运输条例》第15、36条](https://www.suzhou.gov.cn/szsrmzf/gbdfxfg/202207/1e800e09507a432c960b475adbe206e4.shtml)和[《公共汽车客运管理条例》第17、53条](https://www.jsrd.gov.cn/qwfb/d_sjfg/202310/t20231012_1191736.shtml)的模型也有同类误译。[查看三处证明](Suzhou/Checks.lean#L243-L304)

### 7. 垃圾在小区已被拒收，处置厂还会触发拒收义务吗？

[《苏州市生活垃圾分类管理条例》第23、27条](https://www.jsrd.gov.cn/qwfb/d_sjfg/202208/t20220803_1191635.shtml)分别规定收运单位**可以拒收**、处置单位**应当拒收**。两次交接共用一个“仍不分类”的判断，会让模型同时触发两条规则。分开记录后，只有垃圾已交到处置单位、该单位已要求分类且对方仍不分类，才触发第27条的拒收义务。[查看证明](Suzhou/Checks.lean#L306-L331)

## 参与校订

欢迎通过 [Issues](https://github.com/reaganm99/Suzhou-Law-in-Lean/issues) 提出校订意见。请注明法规全名、条款项、适用的文本版本和正式来源。若涉及逻辑表达，请一并说明哪些条件会使现有规则得出不同结果，方便他人复核。

修改中文底本时，请同步更新来源、正文摘要和校勘记录。修改逐条规则时，请调整 [generate.py](generate.py) 的生成逻辑或 `refine` 中的对应条文。数值比较的提取逻辑见 [bounds.py](bounds.py)。运行 `python3 -B generate.py` 会覆盖同名逐条文件和总入口，保留独立模型。重新生成后，请再次执行构建和核验命令。

## 逐件目录

部分长标题按主题简写。点击链接可查看法规全称、原文和逐条形式化规则。

| 逐条文件 | 条或项 | 对照来源 |
|---|---:|---|
| [苏州园林保护和管理条例](Suzhou/苏州园林保护和管理条例.lean) | 29 | [国家库](https://flk.npc.gov.cn/detail?id=4028abcc61277793016127c98f7d0a6e) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/201608/t20160805_1191412.shtml) |
| [苏州国家历史文化名城保护条例](Suzhou/苏州国家历史文化名城保护条例.lean) | 49 | [国家库](https://flk.npc.gov.cn/detail?id=2c90e5b9617a3e4901618cd8f4470312) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/201712/t20171211_1191451.shtml) |
| [苏州市专业技术人员继续教育条例](Suzhou/苏州市专业技术人员继续教育条例.lean) | 19 | [国家库](https://flk.npc.gov.cn/detail?id=4028abcc61277793016127c4c1ca0597) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/200901/t20090112_1191276.shtml) |
| [苏州市中小学生人身伤害事故预防与处理条例](Suzhou/苏州市中小学生人身伤害事故预防与处理条例.lean) | 38 | [国家库](https://flk.npc.gov.cn/detail?id=4028abcc61277793016127ca9e950b17) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/200812/t20081231_1191258.shtml) |
| [苏州市中小学生心理健康促进条例](Suzhou/苏州市中小学生心理健康促进条例.lean) | 45 | [国家库](https://flk.npc.gov.cn/detail?id=ff8081819c46fdc3019c9418fd1b3853) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202601/t20260127_1305118.shtml) |
| [苏州市乡村建设条例](Suzhou/苏州市乡村建设条例.lean) | 62 | [国家库](https://flk.npc.gov.cn/detail?id=ff8081818d736dae018dc53651ce6eb0) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202401/t20240130_1191767.shtml) |
| [苏州市人工智能产业发展和应用促进条例](Suzhou/苏州市人工智能产业发展和应用促进条例.lean) | 61 | [国家库](https://flk.npc.gov.cn/detail?id=ff808181a1440bbc01a19a1577a47c40) · [校勘转载](https://www.smartcity.team/policies/%E5%A4%A7%E6%A8%A1%E5%9E%8B%E6%94%BF%E7%AD%96%E5%BA%93/suzhou_ai_law/) |
| [代表议案工作（条例）](Suzhou/苏州市人民代表大会代表议案工作条例.lean) | 27 | [国家库](https://flk.npc.gov.cn/detail?id=ff8081819cf9f6cf019db8646f5e77f4) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202604/t20260415_1322959.shtml) |
| [促进全民阅读、推进书香社会建设（决定）](Suzhou/苏州市人民代表大会常务委员会关于促进全民阅读推进书香社会建设的决定.lean) | 18 | [国家库](https://flk.npc.gov.cn/detail?id=ff808181927f093101941ab82ce666d8) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202412/t20241217_1191846.shtml) |
| [执法检查（规定）](Suzhou/苏州市人民代表大会常务委员会关于执法检查的规定.lean) | 18 | [国家库](https://flk.npc.gov.cn/detail?id=4028abcc6127779301612837fe9e7778) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/200812/t20081231_1191310.shtml) |
| [讨论、决定重大事项（规定）](Suzhou/苏州市人民代表大会常务委员会讨论、决定重大事项的规定.lean) | 18 | [国家库](https://flk.npc.gov.cn/detail?id=ff80818188c8b06b018929f89e36499c) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202306/t20230607_1191707.shtml) |
| [苏州市优化营商环境条例](Suzhou/苏州市优化营商环境条例.lean) | 63 | [国家库](https://flk.npc.gov.cn/detail?id=ff808181927f0e7b01967bd42f9e4c03) · [地方文本](https://www.suzhou.gov.cn/szsrmzf/gbdfxfg/202505/265b6735f4444d3c9e9f41161da7c341.shtml) |
| [苏州市低空经济促进条例](Suzhou/苏州市低空经济促进条例.lean) | 56 | [国家库](https://flk.npc.gov.cn/detail?id=ff80818198a7eafa0198f39fb7e5694f) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202508/t20250805_1191908.shtml) |
| [苏州市住宅区物业管理条例](Suzhou/苏州市住宅区物业管理条例.lean) | 86 | [国家库](https://flk.npc.gov.cn/detail?id=ff8081817e008eb5017e0a87150e287d) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202112/t20211209_1191602.shtml) |
| [苏州市供水条例](Suzhou/苏州市供水条例.lean) | 44 | [国家库](https://flk.npc.gov.cn/detail?id=ff80808176d5cbce0176d65ea1e2012c) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202012/t20201209_1191564.shtml) |
| [苏州市公共汽车客运管理条例](Suzhou/苏州市公共汽车客运管理条例.lean) | 57 | [国家库](https://flk.npc.gov.cn/detail?id=ff8081818b6b5560018b6f020bb10f6b) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202310/t20231012_1191736.shtml) |
| [苏州市公路条例](Suzhou/苏州市公路条例.lean) | 43 | [国家库](https://flk.npc.gov.cn/detail?id=4028abcc612777930161283a69fd79e4) · [地方文本](https://www.suzhou.gov.cn/szsrmzf/gbdfxfg/202209/0fb70003a4a94fe1a49e6f0b48234d13.shtml) |
| [苏州市养犬管理条例](Suzhou/苏州市养犬管理条例.lean) | 42 | [国家库](https://flk.npc.gov.cn/detail?id=ff80818182ee3ce70182f18ce28a0634) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202208/t20220803_1191637.shtml) |
| [苏州市内河交通安全管理条例](Suzhou/苏州市内河交通安全管理条例.lean) | 46 | [国家库](https://flk.npc.gov.cn/detail?id=2c90e5ba617a3f5b0161c5d8c06805e2) · [地方文本](https://www.suzhou.gov.cn/szsrmzf/gbdfxfg/202207/1e800e09507a432c960b475adbe206e4.shtml) |
| [苏州市出租房屋居住安全管理条例](Suzhou/苏州市出租房屋居住安全管理条例.lean) | 31 | [国家库](https://flk.npc.gov.cn/detail?id=2c90e5b9688824190168ac3a4b140a6f) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/201901/t20190122_1191494.shtml) |
| [苏州市制定地方性法规条例](Suzhou/苏州市制定地方性法规条例.lean) | 72 | [国家库](https://flk.npc.gov.cn/detail?id=ff8081818f19d612018f61c176012cb5) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202405/t20240522_1191791.shtml) |
| [苏州市古城墙保护条例](Suzhou/苏州市古城墙保护条例.lean) | 25 | [国家库](https://flk.npc.gov.cn/detail?id=2c90e5ba617a3f5b01618cdc58f30310) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/201712/t20171211_1191450.shtml) |
| [苏州市古建筑保护条例](Suzhou/苏州市古建筑保护条例.lean) | 23 | [国家库](https://flk.npc.gov.cn/detail?id=ff808181842c261c018435dc71fa1905) · [地方文本](https://www.suzhou.gov.cn/szsrmzf/gbdfxfg/202212/4c8e13b3dbcc4c3586ee65f9eb1fc058.shtml) |
| [苏州市古村落保护条例](Suzhou/苏州市古村落保护条例.lean) | 34 | [国家库](https://flk.npc.gov.cn/detail?id=4028abcc61277793016127d08fed104b) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/201401/t20140114_1191384.shtml) |
| [苏州市古树名木保护管理条例](Suzhou/苏州市古树名木保护管理条例.lean) | 20 | [国家库](https://flk.npc.gov.cn/detail?id=4028abcc61277793016127cc08030c54) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/200901/t20090112_1191219.shtml) |
| [苏州市地名管理条例](Suzhou/苏州市地名管理条例.lean) | 39 | [国家库](https://flk.npc.gov.cn/detail?id=4028abcc612777930161283c3c5a7bac) · [校勘转载](https://falvdb.com/law/codex/acts/351142-%E8%8B%8F%E5%B7%9E%E5%B8%82%E5%9C%B0%E5%90%8D%E7%AE%A1%E7%90%86%E6%9D%A1%E4%BE%8B%EF%BC%882012%E5%B9%B4%E4%BF%AE%E6%AD%A3%E6%9C%AC%EF%BC%89) |
| [苏州市城乡规划条例](Suzhou/苏州市城乡规划条例.lean) | 45 | [国家库](https://flk.npc.gov.cn/detail?id=ff80808174a08a160174bf1c8b390fff) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202008/t20200810_1191544.shtml) |
| [苏州市城市市容和环境卫生管理条例](Suzhou/苏州市城市市容和环境卫生管理条例.lean) | 53 | [国家库](https://flk.npc.gov.cn/detail?id=ff8081818c24da9e018ca420dd965682) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202312/t20231208_1191753.shtml) |
| [苏州市城市更新条例](Suzhou/苏州市城市更新条例.lean) | 49 | [国家库](https://flk.npc.gov.cn/detail?id=ff808181927f127601967bbd20661b9c) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202504/t20250407_1191878.shtml) |
| [苏州市城市绿化条例](Suzhou/苏州市城市绿化条例.lean) | 42 | [国家库](https://flk.npc.gov.cn/detail?id=ff808181857bca5e018584fc0e94141e) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202211/t20221130_1191670.shtml) |
| [苏州市基层法治建设条例](Suzhou/苏州市基层法治建设条例.lean) | 42 | [国家库](https://flk.npc.gov.cn/detail?id=ff808181927f0e7b01967bc331e64b75) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202504/t20250407_1191879.shtml) |
| [苏州市大运河文化保护传承利用条例](Suzhou/苏州市大运河文化保护传承利用条例.lean) | 42 | [国家库](https://flk.npc.gov.cn/detail?id=ff80818186548a900186582004a068ff) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202301/t20230130_1191695.shtml) |
| [苏州市太湖生态岛条例](Suzhou/苏州市太湖生态岛条例.lean) | 35 | [国家库](https://flk.npc.gov.cn/detail?id=ff8081817a332fe2017a37c1e73c05e6) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202106/t20210602_1191577.shtml) |
| [苏州市妇女权益保障条例](Suzhou/苏州市妇女权益保障条例.lean) | 43 | [国家库](https://flk.npc.gov.cn/detail?id=ff80808174a08f0e0174a0ca8d500150) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202008/t20200810_1191545.shtml) |
| [苏州市安全生产条例](Suzhou/苏州市安全生产条例.lean) | 50 | [国家库](https://flk.npc.gov.cn/detail?id=ff80818194a5cf290195414601162524) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202502/t20250205_1191867.shtml) |
| [苏州市实施《中华人民共和国文物保护法》办法](Suzhou/苏州市实施《中华人民共和国文物保护法》办法.lean) | 28 | [国家库](https://flk.npc.gov.cn/detail?id=4028abcc612777930161283de2a97d60) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/201608/t20160805_1191414.shtml) |
| [苏州市客运出租汽车管理条例](Suzhou/苏州市客运出租汽车管理条例.lean) | 45 | [国家库](https://flk.npc.gov.cn/detail?id=ff8081819c46fdc3019c9410fdf0377d) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202601/t20260127_1305117.shtml) |
| [苏州市居家养老服务条例](Suzhou/苏州市居家养老服务条例.lean) | 28 | [国家库](https://flk.npc.gov.cn/detail?id=4028abcc61277793016127c8cb4b09a3) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/201511/t20151127_1191401.shtml) |
| [苏州市市政设施管理条例](Suzhou/苏州市市政设施管理条例.lean) | 56 | [国家库](https://flk.npc.gov.cn/detail?id=4028abcc612777930161283def357d6d) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/201608/t20160805_1191411.shtml) |
| [苏州市市民体育健身条例](Suzhou/苏州市市民体育健身条例.lean) | 25 | [国家库](https://flk.npc.gov.cn/detail?id=4028abcc61277793016128873fb93eb0) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/201608/t20160805_1191416.shtml) |
| [苏州市平安建设条例](Suzhou/苏州市平安建设条例.lean) | 51 | [国家库](https://flk.npc.gov.cn/detail?id=ff808181927f127601967bd5774f1ca4) · [地方文本](https://www.suzhou.gov.cn/szsrmzf/gbdfxfg/202505/265b6735f4444d3c9e9f41161da7c341.shtml) |
| [苏州市慈善促进条例](Suzhou/苏州市慈善促进条例.lean) | 31 | [国家库](https://flk.npc.gov.cn/detail?id=ff808181905e6917019072afef173c3f) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202406/t20240604_1191810.shtml) |
| [苏州市房屋使用安全管理条例](Suzhou/苏州市房屋使用安全管理条例.lean) | 48 | [国家库](https://flk.npc.gov.cn/detail?id=2c90e5ba64fa820601658a512b0b0e90) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/201808/t20180807_1191472.shtml) |
| [苏州市排水管理条例](Suzhou/苏州市排水管理条例.lean) | 29 | [国家库](https://flk.npc.gov.cn/detail?id=4028abcc61277793016127c657b30728) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/201412/t20141201_1191393.shtml) |
| [苏州市教育督导条例](Suzhou/苏州市教育督导条例.lean) | 24 | [国家库](https://flk.npc.gov.cn/detail?id=ff8081818a1cb709018a251b1fac225b) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202308/t20230808_1191720.shtml) |
| [苏州市数据条例](Suzhou/苏州市数据条例.lean) | 70 | [国家库](https://flk.npc.gov.cn/detail?id=ff808181857bbb76018584f63d76114b) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202211/t20221130_1191669.shtml) |
| [苏州市文明行为促进条例](Suzhou/苏州市文明行为促进条例.lean) | 45 | [国家库](https://flk.npc.gov.cn/detail?id=ff8081817e9b236f017f000934b01590) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202201/t20220117_1191616.shtml) |
| [苏州市旅游条例](Suzhou/苏州市旅游条例.lean) | 45 | [国家库](https://flk.npc.gov.cn/detail?id=2c90e5bb65c68cfd0167dfc281ab433b) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/201811/t20181128_1191485.shtml) |
| [苏州市昆曲保护条例](Suzhou/苏州市昆曲保护条例.lean) | 16 | [国家库](https://flk.npc.gov.cn/detail?id=4028abcc61277793016127c5eab406ba) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/200812/t20081231_1191296.shtml) |
| [苏州市智能车联网发展促进条例](Suzhou/苏州市智能车联网发展促进条例.lean) | 44 | [国家库](https://flk.npc.gov.cn/detail?id=ff8081818b6b80c1018b6efdf11a0aef) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202310/t20231012_1191735.shtml) |
| [苏州市档案条例](Suzhou/苏州市档案条例.lean) | 44 | [国家库](https://flk.npc.gov.cn/detail?id=2c90e5ba617a3f5b0161c65f3dae05ff) · [地方文本](https://www.suzhou.gov.cn/szsrmzf/gbdfxfg/202207/1e800e09507a432c960b475adbe206e4.shtml) |
| [苏州市河道管理条例](Suzhou/苏州市河道管理条例.lean) | 39 | [国家库](https://flk.npc.gov.cn/detail?id=ff8081819ff54ab801a084004c7f1f7d) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202608/t20260812_1351067.shtml) |
| [苏州市洞庭山碧螺春茶保护条例](Suzhou/苏州市洞庭山碧螺春茶保护条例.lean) | 27 | [国家库](https://flk.npc.gov.cn/detail?id=ff8081818d736ac1018dc53b8f163023) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202401/t20240130_1191768.shtml) |
| [苏州市消防条例](Suzhou/苏州市消防条例.lean) | 49 | [国家库](https://flk.npc.gov.cn/detail?id=4028abcc6127779301612834e46a74ef) · [地方文本](https://www.suzhou.gov.cn/szsrmzf/gbdfxfg/202210/b4dc5debe3c5484aa77a5346bce7dae4.shtml) |
| [苏州市湿地保护条例](Suzhou/苏州市湿地保护条例.lean) | 39 | [国家库](https://flk.npc.gov.cn/detail?id=ff8081819b697220019b733fa6a40814) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202512/t20251229_1191943.shtml) |
| [苏州市献血条例](Suzhou/苏州市献血条例.lean) | 38 | [国家库](https://flk.npc.gov.cn/detail?id=ff8080816fbc57c101712a54ef814060) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202003/t20200311_1191534.shtml) |
| [苏州市生态补偿条例](Suzhou/苏州市生态补偿条例.lean) | 24 | [国家库](https://flk.npc.gov.cn/detail?id=4028abcc61277793016127c66013072c) · [地方文本](https://www.suzhou.gov.cn/szsrmzf/gbdfxfg/202208/7e895fc985e74a7ca0e6239e27fa98c1.shtml) |
| [苏州市生活垃圾分类管理条例](Suzhou/苏州市生活垃圾分类管理条例.lean) | 55 | [国家库](https://flk.npc.gov.cn/detail?id=ff80818182ee3ce70182f186651205b6) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202208/t20220803_1191635.shtml) |
| [苏州市电梯安全条例](Suzhou/苏州市电梯安全条例.lean) | 46 | [国家库](https://flk.npc.gov.cn/detail?id=ff8081817cbae136017cc618642139e0) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202109/t20210930_1191590.shtml) |
| [苏州市知识产权保护与促进条例](Suzhou/苏州市知识产权保护与促进条例.lean) | 38 | [国家库](https://flk.npc.gov.cn/detail?id=ff808181927f0e7b0192b3131d0d747a) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202410/t20241016_1191835.shtml) |
| [苏州市禁止开山采石条例](Suzhou/苏州市禁止开山采石条例.lean) | 14 | [国家库](https://flk.npc.gov.cn/detail?id=ff808181842c27da018435dd08fd1786) · [地方文本](https://www.suzhou.gov.cn/szsrmzf/gbdfxfg/202212/4c8e13b3dbcc4c3586ee65f9eb1fc058.shtml) |
| [苏州市禁止燃放烟花爆竹条例](Suzhou/苏州市禁止燃放烟花爆竹条例.lean) | 22 | [国家库](https://flk.npc.gov.cn/detail?id=4028abcc61277793016128281a406ae9) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/201706/t20170607_1191438.shtml) |
| [苏州市禁止猎捕陆生野生动物条例](Suzhou/苏州市禁止猎捕陆生野生动物条例.lean) | 12 | [国家库](https://flk.npc.gov.cn/detail?id=ff80808175265dd40175884f2c1551e5) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202009/t20200930_1191550.shtml) |
| [苏州市科技创新促进条例](Suzhou/苏州市科技创新促进条例.lean) | 70 | [国家库](https://flk.npc.gov.cn/detail?id=ff808181927f127601967bd5cdcd1ca7) · [地方文本](https://www.suzhou.gov.cn/szsrmzf/gbdfxfg/202505/265b6735f4444d3c9e9f41161da7c341.shtml) |
| [苏州市精神卫生条例](Suzhou/苏州市精神卫生条例.lean) | 47 | [国家库](https://flk.npc.gov.cn/detail?id=ff8080816fbc57c101703cc78828558f) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202001/t20200115_1191527.shtml) |
| [苏州市终身学习促进条例](Suzhou/苏州市终身学习促进条例.lean) | 43 | [国家库](https://flk.npc.gov.cn/detail?id=ff80818186548a9001865814381968a8) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202301/t20230130_1191694.shtml) |
| [苏州市节约用水条例](Suzhou/苏州市节约用水条例.lean) | 35 | [国家库](https://flk.npc.gov.cn/detail?id=ff8081819ff541ea01a083ffb4012c00) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202608/t20260812_1351068.shtml) |
| [苏州市轨道交通条例](Suzhou/苏州市轨道交通条例.lean) | 59 | [国家库](https://flk.npc.gov.cn/detail?id=ff808181842c261c018435dcdbde1907) · [地方文本](https://www.suzhou.gov.cn/szsrmzf/gbdfxfg/202212/4c8e13b3dbcc4c3586ee65f9eb1fc058.shtml) |
| [苏州市道路交通安全条例](Suzhou/苏州市道路交通安全条例.lean) | 57 | [国家库](https://flk.npc.gov.cn/detail?id=ff80818182ee363f0182f1861af20604) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/202208/t20220803_1191634.shtml) |
| [苏州市道路运输条例](Suzhou/苏州市道路运输条例.lean) | 45 | [国家库](https://flk.npc.gov.cn/detail?id=2c90e5bb617a3f0f0161c6564c4d05e9) · [地方文本](https://www.suzhou.gov.cn/szsrmzf/gbdfxfg/202207/1e800e09507a432c960b475adbe206e4.shtml) |
| [苏州市长江防洪工程管理条例](Suzhou/苏州市长江防洪工程管理条例.lean) | 18 | [国家库](https://flk.npc.gov.cn/detail?id=ff8081818a22132f018a251c675b06c4) · [地方文本](https://www.suzhou.gov.cn/szsrmzf/gbdfxfg/202309/d70766f2be314724ac23b6b9516a743f.shtml) |
| [苏州市阳澄湖水源水质保护条例](Suzhou/苏州市阳澄湖水源水质保护条例.lean) | 36 | [国家库](https://flk.npc.gov.cn/detail?id=ff808181a1440bbc01a19a1ce82f7c95) · [地方文本](https://www.rd.suzhou.gov.cn/lfgz/012002/20261016/6a5ba388-ba76-41e6-9e3e-440d5ed9bff4.html) |
| [苏州市非物质文化遗产保护条例](Suzhou/苏州市非物质文化遗产保护条例.lean) | 29 | [国家库](https://flk.npc.gov.cn/detail?id=4028abcc61277793016127c8c229099a) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/201311/t20131114_1191383.shtml) |
| [苏州市残疾人保障条例](Suzhou/苏州市残疾人保障条例.lean) · 效力待核 | 42 | [国家库](https://flk.npc.gov.cn/detail?id=2c90e5ba6a291d8f016df6a7ce58013e) · [地方文本](https://www.jsrd.gov.cn/qwfb/d_sjfg/201909/t20190930_1191511.shtml) |
