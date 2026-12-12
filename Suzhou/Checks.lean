import Suzhou.«苏州市节约用水条例»
import Suzhou.«苏州市制定地方性法规条例»
import Suzhou.«苏州市生活垃圾分类管理条例»
import Suzhou.«苏州市出租房屋居住安全管理条例»
import Suzhou.«苏州市献血条例»
import Suzhou.«苏州市供水条例»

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

end Pipe
end Suzhou.Checks
