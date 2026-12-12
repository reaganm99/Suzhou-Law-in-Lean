import Std

/-!
# 《苏州市禁止开山采石条例》逐条语义模型（2022 年修正本）

苏州市政府公报，修改决定及重公布文本
https://www.suzhou.gov.cn/szsrmzf/gbdfxfg/202212/4c8e13b3dbcc4c3586ee65f9eb1fc058.shtml

以一处山体或相关管理事项为一个上下文。第 1、2、14 条分别产生立法信息、
适用范围和施行时间，其余条款可由 `evaluate` 计算。一个结果仅代表本条规定的
要求、禁止、职责、权利、处置或权限。未输出某项结果不推出反向许可或免责。
诸如“非法”“情节严重”和“构成犯罪”等事实须由调用方独立认定。

日期按苏州当地民事日期，金额单位为人民币分。条款号随每项输出保留。
-/

namespace Suzhou.Quarry
open Std.Time

/-- 第一条。目的和依据只作立法信息。末项保留“等”的开放性。 -/
inductive Aim where
  | protectMountainLandforms | protectEcology
  | preserveHistoricAndScenicCityLandscape
  deriving DecidableEq, Repr

inductive Basis where
  | nationalMineralResourcesLaw | jiangsuScenicAreaRegulation
  | otherRelevantLawOrRegulation | localCircumstances
  deriving DecidableEq, Repr

def article01 : List Aim × List Basis :=
  ([.protectMountainLandforms, .protectEcology, .preserveHistoricAndScenicCityLandscape],
   [.nationalMineralResourcesLaw, .jiangsuScenicAreaRegulation,
    .otherRelevantLawOrRegulation, .localCircumstances])

/-- 第十四条原施行日及后续修改决定的施行日。旧法期间不套用此版本。 -/
def article14 : PlainDate := date("2000-02-01")
def revisionEffective : PlainDate := date("2023-01-01")
def thisVersion (day : PlainDate) : Bool := compare day revisionEffective != .lt

inductive Material where
  | sand | stone | earth | other
  deriving BEq, DecidableEq, Repr

/-- 第二条。多个开采物并存时，含砂、石、土中任一项就落入相应范围。 -/
structure Activity where
  inSuzhou : Bool
  onMountain : Bool
  extracted : List Material

def article02 (a : Activity) : Bool :=
  a.inSuzhou && a.onMountain && a.extracted.any (· != .other)

/-- 地区角色均指对此事享有相应辖区、事权的机关。每项角色按符合者逐一实例化。
“有关部门”等不穷举，未指明具体执行机关的处置保留为依法处理。 -/
inductive Department where
  | police | ecology | gardensAndGreening | cultureBroadcastAndTourism
  | marketSupervision | otherConcerned
  deriving DecidableEq, Repr

inductive ObjectKind where
  | enterprise | pit
  deriving BEq, DecidableEq, Repr

inductive Subject where
  | cityGovernment | countyCityOrDistrictGovernment | allLocalGovernments
  | resourcesAndPlanning | relatedDepartment (name : Department)
  | relevantDepartmentsAndUnits | competentDocumentAuthority
  | townshipGovernment | subdistrictOffice
  | allUnits | allPersons | allActors | mountainProtectionResponsible
  | operator (kind : ObjectKind) | restorationResponsible
  | superiorNaturalResources | employingUnitOrSuperiorAuthority
  | competentAuthorityByLaw
  deriving DecidableEq, Repr

/-- 第九至十二条中，不同违法行为各有独立事实，防止串用违法所得、拒改或犯罪认定。 -/
inductive Ground where
  | illegalExtraction | outOfBounds | overdueClosure
  | destructiveOrNoCleanup | noRestoration
  deriving BEq, DecidableEq, Repr

inductive Gain where
  | calculated (fen : Nat)
  | incalculable
  deriving DecidableEq, Repr

/-- 比例罚仅表达本条写明的上限。不为裁量机关选择具体罚款数额。 -/
inductive Fine where
  | cap (gainFen percent : Nat)
  | range (lowFen highFen : Nat)
  deriving DecidableEq, Repr

def yuan (n : Nat) := 100 * n

/-- 交叉相乘可避免按元或分先行舍入造成的上界偏移。 -/
def Fine.withinBounds (f : Fine) (amountFen : Nat) : Bool :=
  match f with
  | .cap g p => decide (100 * amountFen ≤ g * p)
  | .range lo hi => decide (lo ≤ amountFen ∧ amountFen ≤ hi)

/-- 仅在明确“无法计算”时才进入定额档。材料尚缺时不得把缺失值当作该认定。 -/
def proportional (g : Gain) (p lo hi : Nat) : Fine :=
  match g with
  | .calculated n => .cap n p
  | .incalculable => .range (yuan lo) (yuan hi)

def fineFor (g : Ground) (income : Gain) : Fine :=
  match g with
  | .illegalExtraction => proportional income 50 50000 100000
  | .outOfBounds | .destructiveOrNoCleanup => proportional income 30 10000 30000
  | .overdueClosure => .range (yuan 30000) (yuan 50000)
  | .noRestoration => .range (yuan 20000) (yuan 100000)

inductive Document where
  | miningLicence | explosivesUseCertificate | businessLicence
  deriving DecidableEq, Repr

inductive Action where
  | strengthenLeadership | ensureImplementation | superviseLocalBan
  | performAssignedTasksWithinRemit
  | strictlyProtectMountain | illegalQuarrying | establish (k : ObjectKind)
  | promoteProtectionEducation | keepReportingChannelsOpen | reportMountainDamage
  | makeImplementationPlan | arrangeTimedClosure (k : ObjectKind)
  | obtainReviewAndConsentOfCityStandingCommittee
  | reportImplementationToCityStandingCommittee (year : Nat)
  | closeBy (deadline : PlainDate) | promptlyDeregister (doc : Document)
  | respectArea | respectMethod | respectQuantity | restoreWhileExtracting
  | destructiveExtraction | cleanUpByExtractionWithinLimits
  | superviseRestoration | inspectRestoration | fundRestoration
  | takeRestorationResponsibility | organizeRestoration
  | restoreMountainAndEnvironment | followScenicPlanInRestoration
  | orderImmediateStop | orderCorrection | orderClosure | orderCorrectionByDeadline
  | confiscateIllegalIncome | imposeFine (bounds : Fine)
  | revokeMiningLicenceAsPenalty | pursueCriminalLiabilityByLaw
  | orderCorrectionOfOmission (g : Ground) | imposePenaltyDirectly (g : Ground)
  | disciplineStaff | rescindUnlawfullyIssuedLicence
  deriving DecidableEq, Repr

inductive Modality where
  | duty | prohibition | responsibility | right | power | legalConsequence
  deriving DecidableEq, Repr

/-- 条号、款号、项号。缺少款或项时用 0。 -/
structure Source where
  article : Nat
  paragraph : Nat := 0
  item : Nat := 0
  deriving DecidableEq, Repr

structure Norm where
  source : Source
  subject : Subject
  mode : Modality
  action : Action
  deriving DecidableEq, Repr

def emit (s : Source) (who : Subject) (m : Modality) (actions : List Action) : List Norm :=
  actions.map fun a => ⟨s, who, m, a⟩

def whenTrue (b : Bool) (ns : List Norm) := if b then ns else []

def cityAndCounty := [Subject.cityGovernment, .countyCityOrDistrictGovernment]

/-- 第三条。列举各部门的“各自职责范围”约束保留在动作中。 -/
def article03 : List Norm :=
  cityAndCounty.flatMap (fun who =>
    emit ⟨3,1,0⟩ who .duty [.strengthenLeadership, .ensureImplementation]) ++
  emit ⟨3,2,0⟩ .resourcesAndPlanning .responsibility [.superviseLocalBan] ++
  [Department.police, .ecology, .gardensAndGreening, .cultureBroadcastAndTourism,
   .marketSupervision, .otherConcerned].flatMap (fun d =>
    emit ⟨3,3,0⟩ (.relatedDepartment d) .duty [.performAssignedTasksWithinRemit])

/-- 第四条有山体保护和新建限制，新建尚未发生开采也可适用。
省政府同意只解除本句的条件限制。非法开采禁令独立保留。 -/
def article04 (provincialConsent : ObjectKind → Bool) : List Norm :=
  emit ⟨4,0,0⟩ .mountainProtectionResponsible .duty [.strictlyProtectMountain] ++
  emit ⟨4,0,0⟩ .allActors .prohibition [.illegalQuarrying] ++
  [ObjectKind.enterprise, .pit].flatMap (fun k =>
    whenTrue (!provincialConsent k) (emit ⟨4,0,0⟩ .allActors .prohibition [.establish k]))

/-- 第五条。举报是单位、个人的权利，畅通渠道是主管一方的义务。 -/
def article05 : List Norm :=
  [Subject.allLocalGovernments, .resourcesAndPlanning, .relevantDepartmentsAndUnits].flatMap
    (fun who => emit ⟨5,1,0⟩ who .duty [.promoteProtectionEducation, .keepReportingChannelsOpen]) ++
  [Subject.allUnits, .allPersons].flatMap
    (fun who => emit ⟨5,2,0⟩ who .right [.reportMountainDamage])

/-- 第六条。规划实施期内逐年调用一次，年度报告义务以年份区分。 -/
def article06 (year : Nat) (inImplementationPeriod : Bool) : List Norm :=
  emit ⟨6,1,0⟩ .cityGovernment .duty
    [.makeImplementationPlan, .arrangeTimedClosure .enterprise, .arrangeTimedClosure .pit,
     .obtainReviewAndConsentOfCityStandingCommittee] ++
  whenTrue inImplementationPeriod (emit ⟨6,2,0⟩ .cityGovernment .duty
    [.reportImplementationToCityStandingCommittee year])

/-- none 代表该规划没有为此对象规定关闭期限。闭厂后仍可评价是否逾期。
日期比较假定截止日按整日给定。 -/
structure Site where
  kind : ObjectKind
  existing : Bool
  closeBy : Option PlainDate
  closedOn : Option PlainDate
  remnantWithoutPreservationValue : Bool
  scenicPlanningArea : Bool

def Site.wasClosed (s : Site) (day : PlainDate) : Bool :=
  s.closedOn.any fun d => compare d day != .gt

def Site.beforeDeadline (s : Site) (day : PlainDate) : Bool :=
  s.existing && s.kind == .enterprise &&
  s.closeBy.any (fun d => compare day d == .lt)

def Site.cleanupRequired (s : Site) : Bool :=
  s.existing && s.kind == .enterprise && s.remnantWithoutPreservationValue

def Site.missedDeadline (s : Site) (day : PlainDate) : Bool :=
  s.existing && s.closeBy.any (fun d => compare day d == .gt && !s.wasClosed d)

/-- 第七条。注销针对已关闭企业，第二项只限关闭期限前的企业。
第三项的山体条件独立于第二项的截止日期。 -/
def article07 (s : Site) (day : PlainDate) : List Norm :=
  if !s.existing then [] else
  (match s.closeBy with
   | none => []
   | some d =>
      emit ⟨7,0,1⟩ (.operator s.kind) .duty [.closeBy d] ++
      whenTrue (s.kind == .enterprise && s.wasClosed day)
        (emit ⟨7,0,1⟩ .competentDocumentAuthority .duty
          [.promptlyDeregister .miningLicence, .promptlyDeregister .explosivesUseCertificate,
           .promptlyDeregister .businessLicence])) ++
  whenTrue (s.beforeDeadline day)
    (emit ⟨7,0,2⟩ (.operator .enterprise) .duty
      [.respectArea, .respectMethod, .respectQuantity, .restoreWhileExtracting] ++
     emit ⟨7,0,2⟩ (.operator .enterprise) .prohibition [.destructiveExtraction]) ++
  whenTrue s.cleanupRequired
    (emit ⟨7,0,3⟩ (.operator .enterprise) .duty [.cleanUpByExtractionWithinLimits])

/-- 第八条第一、二款。经费数额由条文以外的信息确定。 -/
def article08General : List Norm :=
  cityAndCounty.flatMap (fun who => emit ⟨8,1,0⟩ who .duty
    [.superviseRestoration, .inspectRestoration, .fundRestoration]) ++
  [Subject.townshipGovernment, .subdistrictOffice].flatMap (fun who =>
    emit ⟨8,2,0⟩ who .responsibility [.takeRestorationResponsibility, .organizeRestoration])

/-- 第八条第三、四款。企业的一般整治义务与景区内宕口的规划要求分别列出。 -/
def article08Site (s : Site) : List Norm :=
  whenTrue (s.kind == .enterprise)
    (emit ⟨8,3,0⟩ (.operator .enterprise) .duty [.restoreMountainAndEnvironment]) ++
  whenTrue (s.kind == .pit && s.scenicPlanningArea)
    (emit ⟨8,4,0⟩ .restorationResponsible .duty [.followScenicPlanInRestoration])

/-- 当前对象、开采活动及行政处理所需的外部事实。拒改和犯罪分别按事由记录。
`omittedPenalty` 表示依法应给的行政处罚已被漏处。 -/
structure CaseFacts where
  site : Site
  materials : List Material
  illegalExtraction : Bool
  exceededArea : Bool
  destructiveExtraction : Bool
  failedCleanup : Bool
  failedRestoration : Bool
  seriousRestorationBreach : Bool
  gains : Ground → Gain
  refusedCorrection : Ground → Bool
  crime : Ground → Bool
  omittedPenalty : Ground → Bool

/-- 在本市山体范围内评价一项事实。第十、十一条的不作为也可独立触发。
`day` 按所评价的行为或逾期事实发生日取值。 -/
def triggered (f : CaseFacts) (day : PlainDate) (g : Ground) : Bool :=
  let extraction := article02 ⟨true, true, f.materials⟩
  match g with
  | .illegalExtraction => extraction && f.illegalExtraction
  | .outOfBounds => extraction && f.exceededArea
  | .overdueClosure => f.site.missedDeadline day
  | .destructiveOrNoCleanup =>
      (extraction && f.site.beforeDeadline day && f.destructiveExtraction) ||
      (f.site.cleanupRequired && f.failedCleanup)
  | .noRestoration => f.site.kind == .enterprise && f.failedRestoration

def criminalIf (src : Source) (b : Bool) : List Norm :=
  whenTrue b (emit src .competentAuthorityByLaw .legalConsequence
    [.pursueCriminalLiabilityByLaw])

def revokeIf (src : Source) (b : Bool) : List Norm :=
  whenTrue b (emit src .competentAuthorityByLaw .legalConsequence
    [.revokeMiningLicenceAsPenalty])

/-- 第九条第二款与第十条第二款同型。分别保留来源和对应行为的事实。 -/
def correctionAndConfiscation (src : Source) (g : Ground) (f : CaseFacts) : List Norm :=
  emit src .resourcesAndPlanning .legalConsequence
    [.orderCorrection, .confiscateIllegalIncome, .imposeFine (fineFor g (f.gains g))] ++
  revokeIf src (f.refusedCorrection g)

def article09 (f : CaseFacts) (day : PlainDate) : List Norm :=
  whenTrue (triggered f day .illegalExtraction)
    (emit ⟨9,1,0⟩ .resourcesAndPlanning .legalConsequence
      [.orderImmediateStop, .confiscateIllegalIncome,
       .imposeFine (fineFor .illegalExtraction (f.gains .illegalExtraction))] ++
     criminalIf ⟨9,1,0⟩ (f.crime .illegalExtraction)) ++
  whenTrue (triggered f day .outOfBounds)
    (correctionAndConfiscation ⟨9,2,0⟩ .outOfBounds f)

/-- 第十条第一款的市、县级市（区）政府按管辖实例化，避免对同一事实重复罚款。 -/
def article10 (f : CaseFacts) (day : PlainDate) (cityHasJurisdiction : Bool) : List Norm :=
  let gov : Subject := if cityHasJurisdiction then .cityGovernment else .countyCityOrDistrictGovernment
  whenTrue (triggered f day .overdueClosure)
    (emit ⟨10,1,0⟩ gov .legalConsequence
      [.orderClosure, .confiscateIllegalIncome,
       .imposeFine (fineFor .overdueClosure (f.gains .overdueClosure))] ++
     criminalIf ⟨10,1,0⟩ (f.crime .overdueClosure)) ++
  whenTrue (triggered f day .destructiveOrNoCleanup)
    (correctionAndConfiscation ⟨10,2,0⟩ .destructiveOrNoCleanup f)

/-- 第十一条仅引用第八条第三款。此处“情节严重”与其他条款中的“拒不改正”分开。 -/
def article11 (f : CaseFacts) (day : PlainDate) : List Norm :=
  whenTrue (triggered f day .noRestoration)
    (emit ⟨11,0,0⟩ .resourcesAndPlanning .legalConsequence
      [.orderCorrectionByDeadline, .imposeFine (fineFor .noRestoration (f.gains .noRestoration))] ++
     revokeIf ⟨11,0,0⟩ f.seriousRestorationBreach)

/-- 第十二条。两种可选权力，不产生两项必须一并实施的义务。
交叉引用限于第九条的两款及第十条第二款。 -/
def reviewable : List Ground := [.illegalExtraction, .outOfBounds, .destructiveOrNoCleanup]

def article12 (f : CaseFacts) (day : PlainDate) : List Norm :=
  reviewable.flatMap fun g =>
    whenTrue (triggered f day g && f.omittedPenalty g)
      (emit ⟨12,0,0⟩ .superiorNaturalResources .power
        [.orderCorrectionOfOmission g, .imposePenaltyDirectly g])

/-- 第十三条。人员身份、主观行为和履职情况分别认定。 -/
inductive StaffRole where
  | resourcesAndPlanning | otherRelatedDepartment | unrelated
  deriving BEq, DecidableEq, Repr

inductive Approval where
  | newSite (k : ObjectKind) | expansion (k : ObjectKind)
  deriving DecidableEq, Repr

structure StaffFacts where
  role : StaffRole
  favoritism : Bool
  abuse : Bool
  neglect : Bool
  unauthorizedApprovals : List Approval
  unlawfullyIssuedLicence : Bool
  failedToStopIllegalExtraction : Bool
  failedToPenalizeIllegalExtraction : Bool
  constitutesCrime : Bool

/-- 对“擅自批准……和颁发采矿许可证”明确暴露并列词的解释选择。
`enumeration` 把两种违法行政行为分别列举，`joint` 要求二者同时发生。
第二款的许可证撤销不取决于这里的选择。 -/
inductive Reading where
  | enumeration | joint
  deriving DecidableEq, Repr

def staffGround (r : Reading) (f : StaffFacts) : Bool :=
  let approval := !f.unauthorizedApprovals.isEmpty
  let improper :=
    match r with
    | .enumeration => approval || f.unlawfullyIssuedLicence
    | .joint => approval && f.unlawfullyIssuedLicence
  f.role != .unrelated && (f.favoritism || f.abuse || f.neglect) &&
    (improper || f.failedToStopIllegalExtraction || f.failedToPenalizeIllegalExtraction)

def article13 (r : Reading) (f : StaffFacts) : List Norm :=
  whenTrue (staffGround r f)
    (emit ⟨13,1,0⟩ .employingUnitOrSuperiorAuthority .legalConsequence [.disciplineStaff] ++
     criminalIf ⟨13,1,0⟩ f.constitutesCrime) ++
  whenTrue f.unlawfullyIssuedLicence
    (emit ⟨13,2,0⟩ .competentAuthorityByLaw .legalConsequence [.rescindUnlawfullyIssuedLicence])

/-- 单次查询。一般治理职责按本市及本年度给出。山体、新建、关闭以及人员履职
可能发生在实际开采之前或之后，故各自独立于“已经开采”判定。
可选项为 none 时跳过该组事实，避免猜测缺失事实的取值。 -/
structure Query where
  day : PlainDate
  inSuzhou : Bool
  mountainMatter : Bool
  planInForceThisYear : Bool
  provincialConsent : ObjectKind → Bool
  cityHasJurisdiction : Bool
  siteFacts : Option CaseFacts
  staffFacts : Option StaffFacts
  reading : Reading

def evaluate (q : Query) : List Norm :=
  if !(thisVersion q.day && q.inSuzhou) then [] else
  article03 ++ article05 ++ article06 q.day.year.toNat q.planInForceThisYear ++
  article08General ++
  whenTrue q.mountainMatter
    (article04 q.provincialConsent ++
      (match q.siteFacts with
       | none => []
       | some f => article07 f.site q.day ++ article08Site f.site ++
                   article09 f q.day ++ article10 f q.day q.cityHasJurisdiction ++
                   article11 f q.day ++ article12 f q.day) ++
      (match q.staffFacts with
       | none => []
       | some f => article13 q.reading f))

section Examples

-- 第十四条与修正决定的时间边界。
example : thisVersion date("2022-12-31") = false := by decide
example : thisVersion date("2023-01-01") = true := by decide
example : article02 ⟨true, true, [.other, .earth]⟩ = true := by decide
example : article02 ⟨false, true, [.stone]⟩ = false := by decide
example : article02 ⟨true, true, [.other]⟩ = false := by decide

-- 同意新建企业不会自动放开新建宕口，也不消除非法开采禁令。
example : article04 (fun k => k == .enterprise) =
  [⟨⟨4,0,0⟩, .mountainProtectionResponsible, .duty, .strictlyProtectMountain⟩,
   ⟨⟨4,0,0⟩, .allActors, .prohibition, .illegalQuarrying⟩,
   ⟨⟨4,0,0⟩, .allActors, .prohibition, .establish .pit⟩] := by decide

private def exampleSite : Site :=
  ⟨.enterprise, true, some date("2026-04-30"), none, true, false⟩

example : exampleSite.beforeDeadline date("2026-04-29") = true := by decide
example : exampleSite.missedDeadline date("2026-04-30") = false := by decide
example : exampleSite.missedDeadline date("2026-05-01") = true := by decide
example : ({exampleSite with closedOn := some date("2026-04-30")} : Site).missedDeadline
    date("2026-05-01") = false := by decide

-- 101 分的 50% 上限允许 50 分、排除 51 分。零所得与无法计算分开。
example : (fineFor .illegalExtraction (.calculated 101)).withinBounds 50 = true := by decide
example : (fineFor .illegalExtraction (.calculated 101)).withinBounds 51 = false := by decide
example : fineFor .illegalExtraction (.calculated 0) = .cap 0 50 := by decide
example : (fineFor .illegalExtraction .incalculable).withinBounds (yuan 50000) = true := by decide
example : (fineFor .illegalExtraction .incalculable).withinBounds (yuan 100000) = true := by decide
example : (fineFor .illegalExtraction .incalculable).withinBounds (yuan 100000 + 1) = false := by decide
example : (fineFor .outOfBounds .incalculable).withinBounds (yuan 10000 - 1) = false := by decide
example : (fineFor .destructiveOrNoCleanup (.calculated 100)).withinBounds 30 = true := by decide
example : (fineFor .overdueClosure .incalculable).withinBounds (yuan 30000) = true := by decide
example : (fineFor .noRestoration .incalculable).withinBounds (yuan 20000 - 1) = false := by decide

private def cleanup : CaseFacts :=
  ⟨exampleSite, [], false, false, false, true, false, false, fun _ => .incalculable,
   fun _ => true, fun _ => false, fun _ => true⟩

-- 未发生实际开采，清理性开采义务仍可落空。逾期关闭单独处理。
example : article09 cleanup date("2026-05-01") = [] := by decide
example : triggered cleanup date("2026-05-01") .destructiveOrNoCleanup = true := by decide
example : article12 cleanup date("2026-05-01") =
  [⟨⟨12,0,0⟩, .superiorNaturalResources, .power, .orderCorrectionOfOmission .destructiveOrNoCleanup⟩,
   ⟨⟨12,0,0⟩, .superiorNaturalResources, .power, .imposePenaltyDirectly .destructiveOrNoCleanup⟩] := by decide
example : article12 {cleanup with failedCleanup := false, failedRestoration := true}
    date("2026-05-01") = [] := by decide

-- 许可证撤销不以工作人员已受处分为条件。
private def licence : StaffFacts :=
  ⟨.resourcesAndPlanning, false, true, false, [], true, false, false, false⟩
example : staffGround .enumeration licence = true := by decide
example : article13 .joint licence =
  [⟨⟨13,2,0⟩, .competentAuthorityByLaw, .legalConsequence, .rescindUnlawfullyIssuedLicence⟩] := by decide

end Examples
end Suzhou.Quarry
