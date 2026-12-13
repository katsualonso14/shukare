# 日次達成モーダルの演出強化 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** できた日の `DailyAchievementDialog` に、紙吹雪・連続日数のめくれ・今日のドットの光の輪を足す。

**Architecture:** 演出はすべて presentation 層のウィジェット内で完結させる。紙吹雪は新ファイル `confetti_burst.dart`（`CustomPainter`）、めくれと光の輪は `daily_achievement_dialog.dart` 内のプライベートウィジェット。domain・provider・calendar_screen・analytics は触らない。

**Tech Stack:** Flutter 3.38.2（fvm）、flutter_test。

**Spec:** `docs/superpowers/specs/2026-12-13-daily-celebration-design.md`

## Global Constraints

- パッケージを追加しない
- `analytics_service.dart` と `calendar_screen.dart` を変更しない（並行の Firebase ブランチと衝突させない）
- 調整日（adjusted）の見た目・挙動は変えない
- `MediaQuery.disableAnimations == true` のとき紙吹雪と光の輪を出さない
- 紙吹雪の色は `AppColors.sage / roseDust / dustyBlush / checkGreenLight / secondary` のみ。通常28粒・節目60粒
- `fvm flutter analyze` 警告ゼロ、`fvm flutter test` 全通過

## Review Focus

- streak=2 の日：前の見出しは「はじめの1日」→「2日連続」にめくれる（「1日連続」と出さない）→ Task 1 のテスト
- 節目の日：めくれ先が「7日達成 🎉」（achievementMilestone）になる → Task 1 のテスト
- 視差効果を減らす on：紙吹雪・光の輪が出ない、めくれも即座に最終見出し → Task 2・3 のテスト
- 紙吹雪が閉じるボタンのタップを奪わない（IgnorePointer）→ Task 2 のテスト（ボタンを tap して pop できる）
- アニメ完了後に古い見出しがツリーに残らない（既存テストの find.text が壊れない）→ Task 1 のテスト

---

### Task 1: 連続日数のめくれ（_RollingHeadline）

**Files:**
- Modify: `app/lib/presentation/pages/calendar/widgets/daily_achievement_dialog.dart`（`_Header` の見出し Text を置き換え）
- Test: `app/test/presentation/pages/calendar/widgets/daily_achievement_dialog_test.dart`

**Interfaces:**
- Produces: `_DailyAchievementDialogState._previousHeadline(AppLocalizations) -> String?`（success かつ streak>=2 のときだけ非 null。streak-1>=2 なら `achievementStreak(streak-1)`、そうでなければ `achievementStart`）。`_Header` に `previousHeadline` 引数を足す。

- [ ] **Step 1: 失敗するテストを書く**
  - `できた日は前日の見出しから今日の見出しへめくれる`：streak=7(非節目にするため 8 を使う)。pump 直後〜0.3s 時点で '7日連続' が見え、pumpAndSettle 後は '8日連続' のみ・'7日連続' は findsNothing
  - `2日目は「はじめの1日」からめくれる`：streak=2。途中で 'はじめの1日'、settle 後 '2日連続' のみ
  - `節目は達成見出しへめくれる`：streak=7。settle 後 '7日達成 🎉'、途中で '6日連続'
  - `1日目はめくれない`：streak=1。pump 直後から 'はじめの1日' が1つだけ
- [ ] **Step 2: `fvm flutter test test/presentation/pages/calendar/widgets/daily_achievement_dialog_test.dart` で FAIL を確認**
- [ ] **Step 3: 実装**。controller の Interval(0.15, 0.5) で、旧見出しは上へ抜けてフェードアウト、新見出しは下から入る。Interval 開始前は旧のみ、終了後は新のみを返す（Stack は遷移中だけ）。`disableAnimations` なら常に新のみ
- [ ] **Step 4: 同コマンドで PASS（既存テストも）**
- [ ] **Step 5: コミット** `feat: 連続日数が前日から今日へめくれる見出しにする`

### Task 2: 紙吹雪（ConfettiBurst）

**Files:**
- Create: `app/lib/presentation/pages/calendar/widgets/confetti_burst.dart`
- Modify: `daily_achievement_dialog.dart`（Dialog の中身を Stack にし、success かつ !disableAnimations のとき上に重ねる。TickerProviderStateMixin に変え、1800ms の別 controller を持つ）
- Test: `app/test/presentation/pages/calendar/widgets/confetti_burst_test.dart`、既存 dialog テスト

**Interfaces:**
- Produces: `class ConfettiBurst extends StatefulWidget { const ConfettiBurst({super.key, required int particleCount, int seed = 7, Duration duration = const Duration(milliseconds: 1800)}); }`（自前で controller を持ち、initState で forward。IgnorePointer で包む）／`static int confettiCountFor({required bool isMilestone})` → 28 or 60（`ConfettiBurst` の static）

- [ ] **Step 1: 失敗するテストを書く**
  - `confettiCountFor は通常28・節目60`
  - dialog: `できた日は紙吹雪を出す`（find.byType(ConfettiBurst) findsOneWidget）、`調整日は紙吹雪を出さない`、`視差効果を減らす設定では出さない`（MediaQuery(disableAnimations: true) で包む）
  - dialog: `紙吹雪中でも閉じるボタンが押せる`（ボタンを tap → pumpAndSettle → dialog が消える。host を Navigator 経由で show する）
- [ ] **Step 2: FAIL を確認**
- [ ] **Step 3: 実装**。粒は seed 固定の Random で初速（上向き扇 -150°〜-30°、速さ 260〜520 px/s）・回転速度・色・形（四角/丸）・大きさ 5〜9px を決める。位置 = 原点(上辺中央, 上から60px) + v*t + 0.5*g*t²（g=900）。後半 40% でフェードアウト
- [ ] **Step 4: PASS**
- [ ] **Step 5: コミット** `feat: できた日に紙吹雪を降らせる（節目は増量）`

### Task 3: 今日のドットの光の輪

**Files:**
- Modify: `daily_achievement_dialog.dart`（`_WeekStrip._placeToday` の success 分岐で dot の背後に輪を重ねる）
- Test: 既存 dialog テスト

**Interfaces:**
- Produces: 光の輪ウィジェットに `Key('today-glow')`

- [ ] **Step 1: 失敗するテスト** `できた日は今日のドットに光の輪が出る`（Interval 中に find.byKey(Key('today-glow')) findsOneWidget）、調整日・disableAnimations では findsNothing
- [ ] **Step 2: FAIL を確認**
- [ ] **Step 3: 実装**。Interval(0.55, 1.0, easeOut) で輪の直径 28→56、不透明度 0.5→0、色は accent、枠線2px。dot は Stack で上に置く（レイアウトの高さ 34 は変えない：輪は OverflowBox 等ではみ出させる）
- [ ] **Step 4: analyze と全テストで PASS**
- [ ] **Step 5: コミット** `feat: できた日の今日のドットから光の輪を広げる`
