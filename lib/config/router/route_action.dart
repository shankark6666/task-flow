/// How a navigation request changes the page stack.
///
/// [replace] resets the stack to a single page — used for top-level
/// destinations, so the back button never walks backwards through tabs.
/// [push] stacks on top — used for detail and form screens.
enum RouteAction { push, replace }
