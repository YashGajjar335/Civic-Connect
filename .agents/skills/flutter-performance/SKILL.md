---
name: flutter-performance
description: Diagnose and prevent jank, excessive widget rebuilds, main-isolate blocking, and memory leaks in AGY (civic_connect). Use when optimizing slow screens, scrolling lists, large JSON parsing, image rendering, or BLoC rebuild scope.
---

# Flutter Performance

Apply performance optimizations aligned with [GEMINI.md](../../../GEMINI.md) without over-engineering simple UI.

## When to Use

- Addressing dropped frames, janky scrolling, slow startup, or memory growth.
- Optimizing `BlocBuilder` rebuild scope, list rendering, or large JSON deserialization.

## Development Workflow

1. Reproduce and measure in profile mode (`flutter run --profile`) using Flutter DevTools rather than guessing in debug mode.
2. Identify whether bottlenecks are on the **UI thread** (build/layout/Dart work) or **Raster thread** (painting/layers/images).
3. Apply one targeted fix at a time and re-measure.

## Architecture Rules

- Keep heavy JSON decoding/transformation (>16ms) out of `build()` and off the main isolate via `Isolate.run()` or `compute()` inside repositories.
- Do not introduce global state caches or complex memoization frameworks unless profiling proves a bottleneck.

## Coding Conventions

- Add `const` constructors and `const` call sites wherever values are compile-time constants.
- Narrow `BlocBuilder` scope (`buildWhen` or wrapping only the changing subtree, or `context.select`) so static sections do not rebuild unnecessarily.
- Use `ListView.builder` / `GridView.builder` / slivers for long or dynamic lists; avoid `shrinkWrap: true` inside nested scrollables.
- Avoid `IntrinsicHeight` / `IntrinsicWidth` in scrolling items.
- Dispose every `TextEditingController`, `FocusNode`, `AnimationController`, and `StreamSubscription`.

## Good and Bad Examples

**Good — Scoped `BlocBuilder` and lazy `ListView.builder`:**

```dart
BlocBuilder<FeedCubit, FeedState>(
  buildWhen: (prev, curr) => prev != curr,
  builder: (context, state) => switch (state) {
    FeedLoading() => const CommonLoader(),
    FeedLoaded(:final items) => ListView.builder(
        itemCount: items.length,
        itemBuilder: (context, index) => _buildFeedTile(items[index]),
      ),
    FeedError(:final message) => Center(child: Text(message)),
  },
)
```

**Bad — Heavy work in `build()` and non-lazy list:**

```dart
// WRONG: Sorts data on every rebuild and eagerly builds all widgets
@override
Widget build(BuildContext context) {
  final sorted = [...items]..sort((a, b) => a.date.compareTo(b.date));
  return SingleChildScrollView(
    child: Column(children: sorted.map(ItemCard.new).toList()),
  );
}
```

## Testing Requirements

- Write widget tests ensuring large `ListView.builder` lists scroll cleanly (`tester.scrollUntilVisible`) without layout exceptions.

## Verification Checklist

- [ ] No sorting, JSON parsing, or API work inside `build()`.
- [ ] Long lists use `.builder` / slivers without nested `shrinkWrap`.
- [ ] `BlocBuilder` wraps only what needs to rebuild.
- [ ] Controllers and subscriptions are disposed.
- [ ] `flutter analyze` and `flutter test` pass.
