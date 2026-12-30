// The second half of the star wipe from ericwindmill.com, which opens this site at /#star.
// The first half filled the screen with a black star. Here it shrinks away, or onto the star in the tier filter on the wall.
(() => {
  if (location.hash !== '#star') return;
  history.replaceState(null, '', location.pathname + location.search);
  if (matchMedia('(prefers-reduced-motion: reduce)').matches) return;

  const cover = document.createElement('div');
  cover.style.cssText = 'position:fixed;inset:0;z-index:99;overflow:hidden;background:#000';
  document.documentElement.append(cover);

  addEventListener('DOMContentLoaded', async () => {
    // Give the title's font a moment, but never leave the page covered for long.
    await Promise.race([document.fonts.ready, new Promise((done) => setTimeout(done, 800))]);

    const target = document.getElementById('perfect-star')?.getBoundingClientRect();
    const isOnScreen = target && target.bottom > 0 && target.top < innerHeight;
    // The home page, and phones with the tier filter in its drawer, have no star to land on.
    const size = target?.width ? Math.max(target.width, target.height) / 0.92 : 200;
    const x = isOnScreen ? target.left + target.width / 2 : innerWidth / 2;
    const y = isOnScreen ? target.top + target.height / 2 : innerHeight / 2;
    // The star's inner corners are about a quarter of its size from the middle.
    const full = (Math.hypot(innerWidth, innerHeight) / size) * 4;

    cover.innerHTML =
      `<svg viewBox="0 0 100 100" style="position:absolute;overflow:visible;left:${x - size / 2}px;top:${y - size / 2}px;` +
      `width:${size}px;height:${size}px"><polygon fill="#000" stroke="#fff" stroke-width="1.25" stroke-linejoin="round" ` +
      'vector-effect="non-scaling-stroke" points="50,2 67.6,25.7 95.7,35.2 78.5,59.3 78.2,88.8 50,80 21.8,88.8 ' +
      '21.5,59.3 4.3,35.2 32.4,25.7"/></svg>';
    cover.style.background = 'none';
    cover.style.pointerEvents = 'none';
    await cover.firstChild.animate(
      [{ transform: `scale(${full}) rotate(70deg)` }, { transform: `scale(${isOnScreen ? 1 : 0})` }],
      { duration: 1000, easing: 'cubic-bezier(.3, .7, .2, 1)', fill: 'forwards' },
    ).finished;
    cover.remove();
  });
})();
