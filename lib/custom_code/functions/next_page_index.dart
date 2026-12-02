int nextPageIndex(
  int? current,
  int count,
) {
// Always the next page to the right: loopBanners() repeats the banners, so after the last
// one the first slides in from the right and the pager never winds back.
  if (count < 2) return 0;
  return (current ?? 0) + 1;
}
