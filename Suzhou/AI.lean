import Std

/-!
# 《苏州市人工智能产业发展和应用促进条例》第 2、57–61 条

2026 年 10 月 16 日公布。国家法律法规数据库
https://flk.npc.gov.cn/detail?id=ff808181a1440bbc01a19a1577a47c40

一次调用处理一项活动中的一个主体、算法、信息或行为，编号由调用者给定。
“涉及公共利益”“违法”“需要标识”等由外部认定。布尔输入表示已知事实。
otherCovered 指所有经认定涵盖的其余项目，允许为空集。列表长度是模型输出数量。
未输出一条义务、禁令或转介，不据此判定合法、免责或无需履行其他规定。
-/

namespace Suzhou.AI
open Std.Time

/-- 第 2 条第 2 款。保留人工智能的四种载体，将“研究、开发用于模拟、
延伸和扩展人的智能”的目的和性质作为一个完整判断，避免擅自拆成多个门槛。 -/
inductive Form where
  | theory | method | technology | applicationSystem | unrelated
  deriving BEq, DecidableEq, Repr

def article02p2 (form : Form) (meetsHumanIntelligencePurpose : Bool) : Bool :=
  form != .unrelated && meetsHumanIntelligencePurpose

/-- 第 2 条第 1 款。相关性针对上述定义下的产业发展或应用促进。
关联活动本身可以是管理等活动，无须本身属于一种人工智能技术。 -/
structure Context where
  onDate : PlainDate
  inSuzhou : Bool
  relatedToAIIndustryDevelopment : Bool
  relatedToAIApplicationPromotion : Bool

def article02p1 (c : Context) : Bool :=
  c.inSuzhou && (c.relatedToAIIndustryDevelopment || c.relatedToAIApplicationPromotion)

/-- 第 61 条。按苏州当地日期判断，含施行当日，后续版本另行处理。 -/
def article61 : PlainDate := date("2026-12-01")

def inScope (c : Context) : Bool :=
  article02p1 c && (compare c.onDate article61 != .lt)

inductive Quality where
  | integrity | security | confidentiality | availability
  deriving DecidableEq, Repr

inductive Risk where
  | disclosure | loss | damage | theft | tampering | otherCovered
  deriving DecidableEq, Repr

inductive Operation where
  | collect | use | other
  deriving DecidableEq, Repr

inductive Topic where
  | basicPrinciples | purposeAndIntent | mainMechanisms | otherCovered
  deriving DecidableEq, Repr

/-- “等”保留未列举但经认定涵盖的事项。公示的对象是算法推荐服务的相关信息。 -/
inductive Duty where
  | implementClassifiedAndGradedProtectionByLaw
  | maintain (quality : Quality)
  | preventRisk (risk : Risk)
  | followPersonalInformationRules
  | discloseRecommendationServiceAppropriately (topic : Topic)
  deriving DecidableEq, Repr

/-- 各种规范结果分别编码。第 59、60 条只转介外部规范。 -/
inductive Norm where
  | duty57 (actor : Nat) (action : Duty)
  | forbid57UnlawfulAIPersonalInfo (actor : Nat) (operation : Operation)
  | duty58 (provider algorithm : Nat) (action : Duty)
  | followMarkingRules59 (item : Nat)
  | followExistingPenalty60 (conduct : Nat)
  deriving DecidableEq, Repr

def Norm.article : Norm → Nat
  | .duty57 .. | .forbid57UnlawfulAIPersonalInfo .. => 57
  | .duty58 .. => 58
  | .followMarkingRules59 .. => 59
  | .followExistingPenalty60 .. => 60

structure Processing where
  actor : Nat
  processesAIData : Bool
  processesPersonalInfo : Bool

/-- 第 57 条第 1 句。防范风险是行为要求，不将其改写成不得发生事故。 -/
def article57s1 (c : Context) (p : Processing) : List Norm :=
  if inScope c && p.processesAIData then
    let qualities : List Quality := [.integrity, .security, .confidentiality, .availability]
    let risks : List Risk := [.disclosure, .loss, .damage, .theft, .tampering, .otherCovered]
    [.duty57 p.actor .implementClassifiedAndGradedProtectionByLaw] ++
      qualities.map (fun q => .duty57 p.actor (.maintain q)) ++
      risks.map (fun r => .duty57 p.actor (.preventRisk r))
  else []

/-- 第 57 条第 2 句。个人信息处理合规义务有独立的条件。
对利用 AI 违法采集、使用的禁止无须等到该行为已发生才成立。 -/
def article57s2 (c : Context) (p : Processing) : List Norm :=
  if inScope c then
    (if p.processesPersonalInfo then [.duty57 p.actor .followPersonalInformationRules]
     else []) ++
    [.forbid57UnlawfulAIPersonalInfo p.actor .collect,
     .forbid57UnlawfulAIPersonalInfo p.actor .use]
  else []

/-- 在具体行为上匹配上述禁令。“违法”须另有依据，单凭使用 AI 不足以断定。 -/
def matchesBan57 (c : Context) (op : Operation)
    (personalInfo usesAI unlawful : Bool) : Bool :=
  inScope c && personalInfo && usesAI && unlawful &&
    (decide (op = .collect) || decide (op = .use))

structure Algorithm where
  id : Nat
  publicDecisionMaking : Bool
  commercial : Bool
  involvesPublicInterest : Bool

/-- 第 58 条。provider 限于该算法的提供者。公共利益条件仅限定商业领域。 -/
def article58 (c : Context) (a : Algorithm) (provider : Nat)
    (providesThisAlgorithm : Bool) : List Norm :=
  if inScope c && providesThisAlgorithm &&
     (a.publicDecisionMaking || (a.commercial && a.involvesPublicInterest)) then
    let topics : List Topic := [.basicPrinciples, .purposeAndIntent, .mainMechanisms, .otherCovered]
    topics.map (fun t => .duty58 provider a.id (.discloseRecommendationServiceAppropriately t))
  else []

inductive Medium where
  | text | image | audio | video | virtualScene | otherCovered | outside
  deriving BEq, DecidableEq, Repr

structure Information where
  id : Nat
  medium : Medium
  generatedWithAI : Bool
  synthesizedWithAI : Bool
  requiresMarking : Bool

/-- 第 59 条。是否需要标识和如何执行由相关法律、法规及有关规定决定。 -/
def article59 (c : Context) (i : Information) : List Norm :=
  if inScope c && i.medium != .outside &&
      (i.generatedWithAI || i.synthesizedWithAI) && i.requiresMarking then
    [.followMarkingRules59 i.id]
  else []

structure Conduct where
  id : Nat
  violatesThisOrdinance : Bool
  penaltyUnderLawForThisConduct : Bool
  penaltyUnderRegulationForThisConduct : Bool

/-- 第 60 条。已有处罚规定须针对同一行为。本条自身不创设处罚项目及数额。 -/
def article60 (c : Context) (a : Conduct) : List Norm :=
  if inScope c && a.violatesThisOrdinance &&
     (a.penaltyUnderLawForThisConduct || a.penaltyUnderRegulationForThisConduct) then
    [.followExistingPenalty60 a.id]
  else []

section Checks

private def firstDay : Context := ⟨date("2026-12-01"), true, true, false⟩
private def publicCase : Algorithm := ⟨2, true, false, false⟩
private def commercial : Algorithm := ⟨3, false, true, false⟩
private def generated : Information := ⟨4, .text, true, false, true⟩
private def act : Conduct := ⟨5, true, false, true⟩

example : article02p2 .method true = true := by decide
example : article02p2 .unrelated true = false := by decide
example : article02p2 .applicationSystem false = false := by decide
example : inScope { firstDay with onDate := date("2026-11-30") } = false := by decide
example : inScope firstDay = true := by decide
example : inScope { firstDay with inSuzhou := false } = false := by decide
example : inScope ⟨article61, true, false, true⟩ = true := by decide
example : inScope ⟨article61, true, false, false⟩ = false := by decide

example : (article57s1 firstDay ⟨1, true, false⟩).length = 11 := by decide
example : article57s1 firstDay ⟨1, false, true⟩ = [] := by decide
example : article57s2 firstDay ⟨1, false, true⟩ =
    [.duty57 1 .followPersonalInformationRules,
     .forbid57UnlawfulAIPersonalInfo 1 .collect,
     .forbid57UnlawfulAIPersonalInfo 1 .use] := by decide
example : matchesBan57 firstDay .collect true true false = false := by decide
example : matchesBan57 firstDay .use true true true = true := by decide
example : matchesBan57 firstDay .other true true true = false := by decide

example : (article58 firstDay publicCase 1 true).length = 4 := by decide
example : article58 firstDay publicCase 1 false = [] := by decide
example : article58 firstDay commercial 1 true = [] := by decide
example : (article58 firstDay { commercial with involvesPublicInterest := true } 1 true).length
    = 4 := by decide
example : article58 firstDay ⟨3, false, false, true⟩ 1 true = [] := by decide

example : article59 firstDay generated = [.followMarkingRules59 4] := by decide
example : article59 firstDay { generated with requiresMarking := false } = [] := by decide
example : article59 firstDay { generated with generatedWithAI := false } = [] := by decide
example : article59 firstDay ⟨6, .otherCovered, false, true, true⟩ =
    [.followMarkingRules59 6] := by decide
example : article60 firstDay act = [.followExistingPenalty60 5] := by decide
example : article60 firstDay { act with violatesThisOrdinance := false } = [] := by decide
example : article60 firstDay ⟨5, true, false, false⟩ = [] := by decide
example : article60 firstDay ⟨5, true, true, false⟩ = [.followExistingPenalty60 5] := by decide

end Checks
end Suzhou.AI
