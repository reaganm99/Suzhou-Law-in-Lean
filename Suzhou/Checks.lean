import Suzhou.«苏州市节约用水条例»
import Suzhou.«苏州市制定地方性法规条例»
import Suzhou.«苏州市生活垃圾分类管理条例»
import Suzhou.«苏州市出租房屋居住安全管理条例»
import Suzhou.«苏州市献血条例»
import Suzhou.«苏州市供水条例»
import Suzhou.«苏州市住宅区物业管理条例»
import Suzhou.«苏州市排水管理条例»
import Suzhou.«苏州市城市市容和环境卫生管理条例»
import Suzhou.«苏州市生态补偿条例»
import Suzhou.«苏州市客运出租汽车管理条例»
import Suzhou.«苏州市道路运输条例»
import Suzhou.«苏州市公共汽车客运管理条例»

/-! 直接运行逐条文件中的规则，避免只测试独立实现。 -/
namespace Suzhou.Checks

def project (area : Nat) : Facts where
  fact k := if k == "新建项目" then some true else none
  measure k := if k == "规划用地面积" then some (area, 1, "平方米") else none

def water (f : Facts) := «苏州市节约用水条例».art30.rules.map (·.trigger f)
#guard water (project 19999) == List.replicate 3 (some false)
#guard water (project 20000) == List.replicate 3 (some true)
#guard water {} == List.replicate 3 none

def wash (dust : Option Bool) : Facts where
  fact k := match k with
    | "道路冲洗" => some true
    | "喷雾降温" => some false
    | "降尘" => dust
    | _ => none

def restriction (dust : Option Bool) :=
  «苏州市节约用水条例».art31.rules.getLast?.bind fun r => r.trigger (wash dust)
#guard restriction (some false) == some true
#guard restriction (some true) == some false
#guard restriction none == none

def vote (yes total : Nat) : Option Bool :=
  let f : Facts := {
    fact := fun k => if k == "已交付全体会议表决" then some true else none
    measure := fun k => if k == "赞成票占全体代表比例" then some (yes, total, "") else none }
  «苏州市制定地方性法规条例».art33.rules.getLast?.bind (·.trigger f)
#guard vote 50 100 == some false
#guard vote 51 100 == some true
#guard vote 0 0 == none

def personalFine (yuan : Nat) :=
  let rs := «苏州市生活垃圾分类管理条例».art51.rules
  (rs[2]?).map fun r => r.limits.map (·.check yuan 1 "元")
#guard personalFine 49 == some [some false, some true]
#guard personalFine 50 == some [some true, some true]
#guard personalFine 200 == some [some true, some true]
#guard personalFine 201 == some [some true, some false]

def splitLivingRoom (area : Nat) (localBan : Option Bool) : Option Bool :=
  let f : Facts := {
    fact := fun k => if k == "起居室（厅）" then some true else localBan
    measure := fun k => if k == "使用面积" then some (area, 1, "平方米") else none }
  («苏州市出租房屋居住安全管理条例».art11.rules[2]?).bind (·.trigger f)
#guard splitLivingRoom 11 (some false) == some false
#guard splitLivingRoom 12 (some false) == some true
#guard splitLivingRoom 12 (some true) == some false
#guard splitLivingRoom 12 none == none

def lifelong (amount : Nat) :=
  let f : Facts := {measure := fun k =>
    if k == "累计献血量" then some (amount, 1, "毫升") else none}
  («苏州市献血条例».art30.rules[2]?).bind (·.trigger f)
#guard lifelong 799 == some false
#guard lifelong 800 == some true

/-! 《苏州市供水条例》第二十四条第一款第三项、第四项

只比较两项的管径条件，假定没有适用的特别规定。
每项最后一个数值是中心线每侧的保护宽度，前面的数值才是管径条件。
-/
namespace Pipe

def limits (i : Nat) : List Bound :=
  («苏州市供水条例».art24.rules[i]?.map (·.limits)).getD []

#guard limits 3 == [⟨"一百毫米以上", .ge, 100, 1, "毫米"⟩,
  ⟨"不足五百毫米", .lt, 500, 1, "毫米"⟩, ⟨"一米", .eq, 1, 1, "米"⟩]
#guard limits 4 == [⟨"一百毫米以下", .le, 100, 1, "毫米"⟩,
  ⟨"五百毫米", .eq, 500, 1, "毫米"⟩]

def testBound (i j n d : Nat) : Option Bool :=
  (limits i)[j]?.bind (·.check n d "毫米")

/-- 管径为 n/d 毫米。两项的管径条件同时成立，当且仅当管径为 100 毫米。 -/
theorem unique_overlap (n d : Nat) (hd : 0 < d) :
    (testBound 3 0 n d = some true ∧ testBound 3 1 n d = some true ∧
     testBound 4 0 n d = some true) ↔ n = 100 * d := by
  change ((Bound.mk "一百毫米以上" .ge 100 1 "毫米").check n d "毫米" = some true ∧
    (Bound.mk "不足五百毫米" .lt 500 1 "毫米").check n d "毫米" = some true ∧
    (Bound.mk "一百毫米以下" .le 100 1 "毫米").check n d "毫米" = some true) ↔ _
  simp [Bound.check, Nat.ne_of_gt hd]
  <;> omega

-- 距中心线 75 厘米的点，在两个候选宽度下分别判断。
theorem at_75_cm : 75 ≤ (100 : Nat) ∧ ¬ 75 ≤ (50 : Nat) := by decide

end Pipe

/-! 以下对照分开保留原库规则和人工补充的解释。库外依据只用于指定情形。 -/
def trigger (a : Article) (i : Nat) (f : Facts) : Option Bool :=
  a.rules[i]?.bind (·.trigger f)

namespace Fund
-- 物业第84条第7款与第54条第4款。固定主要用途已确定的年度，金额单位为元。
#guard («苏州市住宅区物业管理条例».art84.rules[6]?.map (·.content)) ==
  some "利用业主共有部分产生的收入扣除合理成本之后的收益"
def rule := «苏州市住宅区物业管理条例».art54.rules[5]?
#guard rule.bind (·.trigger { fact := fun k =>
  if k == "公共收益主要用于补充住宅专项维修资金" then some true else none }) == some true

def meets (payment base : Nat) : Option Bool := do
  let r ← rule
  let b ← r.limits[0]?
  b.check payment base ""

def net : Nat := 120000 - 20000
def balance : Nat := net - 20000
#guard meets 45000 net == some false
#guard meets 45000 balance == some true
#guard meets 40000 balance == some true
#guard meets 50000 net == some true
#guard meets 45000 0 == none

-- 先把库中百分比化成整数不等式，用交叉相乘避免浮点误差。
theorem interval (p : Nat) :
    (meets p balance = some true ∧ meets p net = some false) ↔
    (40000 ≤ p ∧ p < 50000) := by
  change (some (decide (p * 2 ≥ 80000)) = some true ∧
          some (decide (p * 2 ≥ 100000)) = some false) ↔ _
  simp
  <;> omega
end Fund

namespace Plant
-- 2026-09-01，城镇污水处理厂。设计及实际日处理能力均为6万立方米。
-- 区分项目类型，比较“新建，或具备条件的改扩建”和现有程序的合取。
inductive Kind where
  | newPlant | retrofit | expand
  deriving BEq, DecidableEq
open Kind

def inputs (k : Kind) (ready : Bool) : Facts where
  fact s :=
    if s == "新建设计日处理能力五万立方米以上的污水处理厂" then some (k == newPlant)
    else if s == "以及改建、扩建设计日处理能力五万立方米以上的污水处理厂具备条件" then
      some (k != newPlant && ready)
    else none

def current (k : Kind) (ready : Bool) :=
  trigger «苏州市节约用水条例».art28 0 (inputs k ready)
def reading (k : Kind) (ready : Bool) := k == newPlant || ready

-- 排水第9条在库中用主体字段保存适用范围，固定情形已经满足。
#guard («苏州市排水管理条例».art9.rules[5]?.map (·.actor)) ==
  some "新建、改建、扩建日处理能力五万立方米以上的城镇污水处理厂"
#guard trigger «苏州市排水管理条例».art9 5 (inputs retrofit false) == some true
#guard reading retrofit false == false
#guard reading retrofit true == true
#guard reading newPlant false == true

-- 独立比较两部条例的文字条件。第28条按上述读法，未触发不表示免除第9条的义务。
theorem retrofit_difference (ready : Bool) :
    (trigger «苏州市排水管理条例».art9 5 (inputs retrofit ready) ≠
      some (reading retrofit ready)) ↔ ready = false := by
  cases ready <;> decide

-- 原库把同一项目的“新建”和“具备条件的改扩建”写成了合取。
theorem missed (k : Kind) (ready : Bool) : current k ready = some false := by
  cases k <;> cases ready <;> decide
end Plant

namespace City
-- 市容第18、45、46条。固定重点地区、有碍市容、堆放物品，比较地点。
-- 省第63条第1项为手工对照，只检查其列举的地点，未决定处罚。
inductive Location where
  | roof | balcony | window
  deriving BEq, DecidableEq
open Location

def coverage (street river : Bool) (loc : Location) : Bool × Option Bool × Bool :=
  let ban := street || river
  let facts : Facts := { fact := fun s =>
    if s == "违反本条例第十八条规定" then some ban
    else if s == "在主要街道两侧和重点地区的临河建筑物的屋顶、阳台和窗外堆放、吊挂、晾晒有碍市容的物品" then some river
    else none }
  (ban, trigger «苏州市城市市容和环境卫生管理条例».art46 0 facts, street && loc != roof)

#guard «苏州市城市市容和环境卫生管理条例».art18.rules[0]?.map (·.mode) == some .ban
#guard «苏州市城市市容和环境卫生管理条例».art45.rules[0]?.map (·.mode) == some .referral
#guard coverage true false balcony == (true,some false,true)
#guard coverage true false roof == (true,some false,false)
#guard coverage false true roof == (true,some true,false)

-- 只临街、不临河。在列举的三个地点中，只有屋顶满足市禁令且不在两项责任条文列举内。
theorem street_only (loc : Location) :
    coverage true false loc = (true, some false, false) ↔ loc = roof := by
  cases loc <;> decide

-- 市设行政处罚裁量基准为库外文件。假定单位、二次及以上、逾期不改，
-- 位置数两端均含本数，金额也按闭区间读。
def bands (places : Nat) := (decide (places ≤ 3), decide (3 ≤ places))
#guard bands 2 == (true,false)
#guard bands 3 == (true,true)
#guard bands 4 == (false,true)
theorem overlap_at_three (places : Nat) :
    bands places = (true, true) ↔ places = 3 := by
  simp [bands]
  <;> omega
theorem common_amount (x : Nat) :
    (200 ≤ x ∧ x ≤ 1000 ∧ 1000 ≤ x ∧ x ≤ 2000) ↔ x = 1000 := by omega
end City

namespace Eco
-- 生态补偿第12条与库外实施细则第10条。只考察整块范围、对象、标准均无变化的次年。
#guard «苏州市生态补偿条例».art12.rules[0]?.map (·.content) == some "实行分类、逐年申报制度"
-- 仅比较水稻田和重要湿地。年度审核有材料可用，与申报人重新提交是两个动作。
inductive Area where
  | riceField | wetland
  deriving DecidableEq
open Area

def needsNewFiling : Area → Bool
  | riceField => true
  | wetland => false

def hasReviewMaterial (a : Area) (filed opinion : Bool) : Bool :=
  if needsNewFiling a then filed else opinion

-- 在未重新申报的情况下，哪一类能凭部门审核意见进入年度审核？
theorem review_without_refiling (a : Area) (opinion : Bool) :
    hasReviewMaterial a false opinion = true ↔ a = wetland ∧ opinion = true := by
  cases a <;> cases opinion <;> decide
end Eco

namespace Taxi
-- 第21条第3项的发现条件已满足。a 表示未采取必要处置，b 表示未报告。
def art21 := «苏州市客运出租汽车管理条例».art21
def art39 := «苏州市客运出租汽车管理条例».art39
def inputs (a b : Bool) : Facts where
  fact s :=
    if s == "发现平台内网约车经营者接入未取得许可的车辆、驾驶员从事网约车运营服务" then some true
    else if s == "违反本条例第二十一条第三项规定" then some (a || b)
    else if s == "网约车聚合平台未采取要求网约车经营者停止相应服务、断开链接等必要的处置措施" then some a
    else if s == "或者未向交通运输部门报告" then some b
    else none

def fulfilled (a b : Bool) :=
  art21.rules[3]?.bind (·.complied (inputs a b) (some (!a && !b)))
def actual (a b : Bool) := trigger art39 3 (inputs a b)

-- 对照规则只替换第39条第2款的连接词结构，保留上游违反事实。
def reference (a b : Bool) : Option Bool := do
  let r ← art39.rules[3]?
  let .both (.both v x) y := r.given | none
  let adjusted := { r with given := .both v (.either x y) }
  adjusted.trigger (inputs a b)

#guard art39.rules[3]?.map (·.content) == some "责令限期改正"
#guard fulfilled false true == some false
#guard actual false true == some false
#guard reference false true == some true
#guard actual true false == some false
theorem difference (a b : Bool) :
    (actual a b ≠ reference a b) ↔ a ≠ b := by
  cases a <;> cases b <;> decide
theorem consistent (a b : Bool) :
    reference a b = (fulfilled a b).map Bool.not := by
  cases a <;> cases b <;> decide
end Taxi

namespace Transport
-- 另两组同构情形。均已确认适用范围，上游违反事实由两个候选事由给出。
-- 道路运输第15、36条，排除应急运输。a 为两端均异地，b 为回程载客未备案。
def coach (a b : Bool) : Option Bool :=
  trigger «苏州市道路运输条例».art36 0 {
    fact := fun s =>
      if s == "违反本条例规定" then some (a || b)
      else if s == "客运经营者从事包车客运活动" then some true
      else if s == "起始地和目的地均不在车籍所在地" then some a
      else if s == "或者单程包车回程载客未备案" then some b
      else none }

-- 公共汽车第17、53条。a 为擅自迁移等，b 为毁坏、污损、覆盖。
def bus (a b : Bool) : Option Bool :=
  trigger «苏州市公共汽车客运管理条例».art53 0 {
    fact := fun s =>
      if s == "违反本条例第十七条第二款、第三款规定" then some (a || b)
      else if s == "擅自迁移、拆除、侵占、关闭公共汽车客运服务设施" then some a
      else if s == "或者毁坏、污损、覆盖公共汽车客运服务设施" then some b
      else none }

theorem missed_one (a b : Bool) :
    ((coach a b ≠ some (a || b)) ↔ a ≠ b) ∧
    ((bus a b ≠ some (a || b)) ↔ a ≠ b) := by
  cases a <;> cases b <;> decide
end Transport

namespace Waste
-- 第23条和第27条分别运行，模拟误把同一事实表用于两次交接。
def art23 := «苏州市生活垃圾分类管理条例».art23
def art27 := «苏州市生活垃圾分类管理条例».art27
def inputs (stillUnsorted : Bool) : Facts where
  fact s := if s == "对仍不分类" then some stillUnsorted else none

#guard art23.rules[1]?.map (·.mode) == some .permission
#guard art27.rules[1]?.map (·.mode) == some .duty
#guard trigger art23 1 (inputs true) == some true
#guard trigger art27 1 (inputs true) == some true

-- 交付与先行要求是该环节自己的前提。未交付时，后一个环节不进入判断。
def atStage (a : Article) (handed asked stillUnsorted : Bool) : Option Bool :=
  if handed && asked then trigger a 1 (inputs stillUnsorted) else none
#guard atStage art23 true true true == some true
#guard atStage art27 false false true == none
#guard atStage art27 true true false == some false
#guard atStage art27 true true true == some true

-- 处置环节的拒收义务只使用本次交付、本环节要求分类与本环节仍未分类的事实。
theorem disposal_stage (handed asked stillUnsorted : Bool) :
    atStage art27 handed asked stillUnsorted = some true ↔
    handed = true ∧ asked = true ∧ stillUnsorted = true := by
  cases handed <;> cases asked <;> cases stillUnsorted <;> decide
end Waste
end Suzhou.Checks
