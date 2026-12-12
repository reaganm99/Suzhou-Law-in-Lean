import Std

/-!
按单个案件、单个主体解释的规范。事实与法律评价由使用者给定。
条件不满足只排除当前规范的触发，不表示许可。文中保留的金额、比例、期限
各自能运算，不假定同一句内所有数值都作用在同一个人或同一笔款项上。
-/
namespace Suzhou

inductive Mode where
  | duty | ban | exemption | power | right | permission | responsibility
  | promote | principle | definition | scope | purpose
  | sanction | referral | commence | repeal | procedure | statement
  deriving Repr, BEq, DecidableEq

inductive Comparison where
  | ge | gt | le | lt | eq
  deriving Repr, BEq, DecidableEq

structure Bound where
  phrase : String
  op : Comparison
  numerator : Nat
  denominator : Nat
  unit : String
  deriving Repr, BEq

/-- 输入非负有理数的分子、分母及单位。未知单位换算和零分母不作判断。 -/
def Bound.check (b : Bound) (n d : Nat) (u : String) : Option Bool :=
  if b.denominator == 0 || d == 0 || b.unit != u then none else
    let x := n * b.denominator
    let y := b.numerator * d
    some (match b.op with
      | .ge => decide (x ≥ y)
      | .gt => decide (x > y)
      | .le => decide (x ≤ y)
      | .lt => decide (x < y)
      | .eq => x == y)

inductive Test where
  | always
  | never
  | fact (key : String)
  | threshold (key : String) (b : Bound)
  | both (p q : Test)
  | either (p q : Test)
  | neg (p : Test)
  deriving Repr, BEq

structure Facts where
  fact : String → Option Bool := fun _ => none
  measure : String → Option (Nat × Nat × String) := fun _ => none

def and3 : Option Bool → Option Bool → Option Bool
  | some false, _ | _, some false => some false
  | some true, some true => some true
  | _, _ => none

def or3 : Option Bool → Option Bool → Option Bool
  | some true, _ | _, some true => some true
  | some false, some false => some false
  | _, _ => none

def Test.eval (f : Facts) : Test → Option Bool
  | .always => some true
  | .never => some false
  | .fact s => f.fact s
  | .threshold key b => do
      let (n, d, u) ← f.measure key
      b.check n d u
  | .both a b => and3 (a.eval f) (b.eval f)
  | .either a b => or3 (a.eval f) (b.eval f)
  | .neg a => (a.eval f).map Bool.not

structure Rule where
  mode : Mode
  actor : String
  given : Test
  exceptIf : Test
  content : String
  limits : List Bound
  deriving Repr, BEq

structure Article where
  number : Nat
  rules : List Rule
  deriving Repr, BEq

structure Regulation where
  title : String
  articles : List Article

/-- 在已确认法域、时效、主体及本条适用范围的前提下检查局部条件。 -/
def Rule.trigger (r : Rule) (f : Facts) : Option Bool :=
  and3 (r.given.eval f) ((r.exceptIf.eval f).map Bool.not)

/-- 解释者为每个法律关系赋予命题。禁止行为与许可行为使用不同的关系。 -/
def Rule.denote (r : Rule) (f : Facts) (relation : Mode → String → String → List Bound → Prop) : Prop :=
  r.trigger f = some true → relation r.mode r.actor r.content r.limits

def Article.denote (a : Article) (f : Facts) (relation : Mode → String → String → List Bound → Prop) : Prop :=
  ∀ r ∈ a.rules, r.denote f relation

/-- 只在已触发且行动已知时给出义务/禁止的履行状态。 -/
def Rule.complied (r : Rule) (f : Facts) (done : Option Bool) : Option Bool :=
  match r.trigger f, r.mode with
  | some true, .duty => done
  | some true, .ban => done.map Bool.not
  | _, _ => none

def Regulation.lookup (law : Regulation) (n : Nat) : Option Article :=
  law.articles.find? (fun a => a.number == n)

theorem excluded (r : Rule) (f : Facts) (h : r.exceptIf.eval f = some true) :
    r.trigger f = some false := by
  unfold Rule.trigger
  rw [h]
  cases r.given.eval f with
  | none => rfl
  | some b => cases b <;> rfl

example : and3 none (some false) = some false := rfl
example : or3 none (some true) = some true := rfl
example : and3 (some true) none = none := rfl
example : (Bound.mk "三分之二以上" .ge 2 3 "").check 4 6 "" = some true := by decide
example : (Bound.mk "五日内" .le 5 1 "日").check 4 1 "工作日" = none := by decide

end Suzhou
