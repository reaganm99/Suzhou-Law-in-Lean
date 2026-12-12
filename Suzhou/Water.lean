import Std

/-!
# 《苏州市节约用水条例》2026 年第二次修正本，第 30、31 条

正文见 https://www.jsrd.gov.cn/qwfb/d_sjfg/202608/t20260812_1351068.shtml
版本见 https://flk.npc.gov.cn/detail?id=ff8081819ff541ea01a083ffb4012c00

条文中的义务、优先顺序、减量要求和禁令分别输出。空列表仅表示这次
没有触发所查询的条文。旧版本、后续修法和其他法源由调用者另行处理。
-/

namespace Suzhou.Water
open Std.Time

/-- 日期是所评价行为的当地日期。第 2 条的地域、事项均由外部事实确定。 -/
structure Context where
  onDate : PlainDate
  inSuzhou : Bool
  waterConservationOrOversight : Bool

/-- 采用本次修正的施行日，区别于第 35 条的初次施行日。 -/
def inScope (c : Context) : Bool :=
  c.inSuzhou && c.waterConservationOrOversight &&
  (compare c.onDate date("2026-08-15") != .lt)

/-- 用非负分数表示规划用地面积，单位为平方米。分母不得为零。 -/
structure Area where
  numerator : Nat
  denominator : Nat
  positive : 0 < denominator

def Area.reachesThreshold (a : Area) : Bool :=
  decide (20000 * a.denominator ≤ a.numerator)

inductive ProjectKind where
  | newBuild | alteration | extension | other
  deriving DecidableEq, BEq, Repr

structure Project where
  id : Nat
  kind : ProjectKind
  plannedLand : Area

/-- 第 31 条两处的三种替代水源。公共供水另列，避免误纳入选项。 -/
inductive Alternative where
  | reclaimed | rain | river
  deriving DecidableEq, Repr

inductive Source where
  | alternative (water : Alternative)
  | publicSupply | other
  deriving DecidableEq, Repr

/-- “符合标准”由适用的水质等标准给定，不能仅凭水源名称推出。 -/
def preferredSource (meetsStandard : Alternative → Bool) : Source → Bool
  | .alternative w => meetsStandard w
  | _ => false

/-- 同一用水行为可同时具有多项用途。“等”的外延须另作判断。 -/
inductive Purpose where
  | urbanGreening | ecologicalLandscape | environmentalSanitation
  | vehicleWashing | construction | otherCovered | other
  deriving DecidableEq, BEq, Repr

structure Use where
  id : Nat
  purposes : List Purpose
  publicGreenIrrigation : Bool
  roadWashing : Bool
  sprayCooling : Bool
  dustSuppression : Bool

def Use.hasPriorityPurpose (u : Use) : Bool :=
  u.purposes.any (· != .other)

/-- 各字段仅描述当前这一用水行为，避免将一处例外扩张到同一主体的其他行为。 -/
def Use.publicSupplyRestriction (u : Use) : Bool :=
  (u.publicGreenIrrigation || u.roadWashing) &&
  !(u.sprayCooling || u.dustSuppression)

inductive Addressee where
  | project (id : Nat)
  | localGovernment (id : Nat)
  | waterUse (id : Nat)
  deriving DecidableEq, Repr

inductive Modality where
  | duty | priority | reduction | prohibition
  deriving DecidableEq, Repr

inductive Action where
  | buildRainPurification
  | buildRainInfiltration
  | buildRainCollectionAndUse
  | planAlternativeSupplyFacilities
  | buildAlternativeSupplyFacilities
  | chooseConformingAlternative
  | reducePublicSupply
  | drawPublicSupply
  deriving DecidableEq, Repr

/-- 具体水源能否满足某项动作中的选源条件。没有选源条件的动作返回 none。 -/
def Action.sourceCondition (a : Action) (meetsStandard : Alternative → Bool)
    (s : Source) : Option Bool :=
  match a with
  | .planAlternativeSupplyFacilities | .buildAlternativeSupplyFacilities =>
    some (match s with | .alternative _ => true | _ => false)
  | .chooseConformingAlternative => some (preferredSource meetsStandard s)
  | .drawPublicSupply => some (decide (s = .publicSupply))
  | _ => none

structure Norm where
  article : Nat
  paragraph : Nat
  subject : Addressee
  modality : Modality
  action : Action
  deriving DecidableEq, Repr

/-- 第 30 条中的三项功能可以由同一套设施实现。无须假设三座独立设施。 -/
def article30 (c : Context) (p : Project) : List Norm :=
  if inScope c && p.kind == .newBuild && p.plannedLand.reachesThreshold then
    [.buildRainPurification, .buildRainInfiltration, .buildRainCollectionAndUse].map
      (fun a => ⟨30, 1, .project p.id, .duty, a⟩)
  else []

/-- 对第 31 条第 1 款中的每一本市各级人民政府分别实例化。 -/
def article31p1 (c : Context) (id : Nat) (isSuzhouPeoplesGovernment : Bool) : List Norm :=
  if inScope c && isSuzhouPeoplesGovernment then
    [⟨31, 1, .localGovernment id, .duty, .planAlternativeSupplyFacilities⟩,
     ⟨31, 1, .localGovernment id, .duty, .buildAlternativeSupplyFacilities⟩]
  else []

/-- 第 31 条第 2 款前后两句各有触发条件。第二句的例外只作用于禁令。 -/
def article31p2 (c : Context) (u : Use) : List Norm :=
  if inScope c then
    (if u.hasPriorityPurpose then
       [⟨31, 2, .waterUse u.id, .priority, .chooseConformingAlternative⟩,
        ⟨31, 2, .waterUse u.id, .reduction, .reducePublicSupply⟩]
     else []) ++
    (if u.publicSupplyRestriction then
       [⟨31, 2, .waterUse u.id, .prohibition, .drawPublicSupply⟩]
     else [])
  else []

section Checks

private def effectiveDay : Context := ⟨date("2026-08-15"), true, true⟩
private def thresholdProject : Project := ⟨1, .newBuild, ⟨20000, 1, by decide⟩⟩
private def washing : Use := ⟨2, [.environmentalSanitation], false, true, false, false⟩

example : article30 effectiveDay thresholdProject =
    [⟨30, 1, .project 1, .duty, .buildRainPurification⟩,
     ⟨30, 1, .project 1, .duty, .buildRainInfiltration⟩,
     ⟨30, 1, .project 1, .duty, .buildRainCollectionAndUse⟩] := by decide

example : article30 effectiveDay
    { thresholdProject with plannedLand := ⟨1999999, 100, by decide⟩ } = [] := by decide
example : (article30 effectiveDay
    { thresholdProject with plannedLand := ⟨2000001, 100, by decide⟩ }).length = 3 := by decide
example : article30 effectiveDay { thresholdProject with kind := .extension } = [] := by decide
example : article30 { effectiveDay with onDate := date("2026-08-14") }
    thresholdProject = [] := by decide
example : article30 { effectiveDay with inSuzhou := false } thresholdProject = [] := by decide
example : (article31p1 effectiveDay 3 true).length = 2 := by decide
example : article31p1 effectiveDay 3 false = [] := by decide
example : article31p2 { effectiveDay with waterConservationOrOversight := false }
    washing = [] := by decide
example : (article31p2 effectiveDay washing).map Norm.modality =
    [.priority, .reduction, .prohibition] := by decide
example : (article31p2 effectiveDay { washing with dustSuppression := true }).map Norm.modality =
    [.priority, .reduction] := by decide
example : (article31p2 effectiveDay { washing with sprayCooling := true }).map Norm.modality =
    [.priority, .reduction] := by decide
example : (article31p2 effectiveDay
    { washing with
      purposes := [.urbanGreening]
      publicGreenIrrigation := true
      roadWashing := false }).map Norm.modality = [.priority, .reduction, .prohibition] := by decide
example : (article31p2 effectiveDay
    { washing with purposes := [.vehicleWashing], roadWashing := false }).map Norm.modality =
    [.priority, .reduction] := by decide
example : Action.chooseConformingAlternative.sourceCondition
    (fun _ => false) (.alternative .rain) = some false := by decide
example : Action.chooseConformingAlternative.sourceCondition
    (fun _ => true) (.alternative .river) = some true := by decide
example : Action.chooseConformingAlternative.sourceCondition
    (fun _ => true) .publicSupply = some false := by decide

end Checks
end Suzhou.Water
