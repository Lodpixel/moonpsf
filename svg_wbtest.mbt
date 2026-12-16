///|
test "SVG merges adjacent bits across byte boundaries" {
  assert_eq(
    svg(tiny(), 0),
    (
      #|<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 9 1" shape-rendering="crispEdges"><rect x="0" y="0" width="1" height="1"/><rect x="7" y="0" width="2" height="1"/></svg>
    ),
  )
}
