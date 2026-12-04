// Frise du programme : le filet vertical se déroule au rythme du défilement et
// chaque étape apparaît quand elle entre à l'écran (repère, puis illustration,
// puis textes). Sans JavaScript ou avec « réduire les animations », tout est affiché.

export function initTimeline() {
  const list = document.querySelector(".timeline");
  if (!list) return;
  const items = [...list.querySelectorAll(".timeline__item")];
  const reduce = matchMedia("(prefers-reduced-motion: reduce)").matches;
  let railTop = 0;
  let railHeight = 0;

  // Le filet relie le premier repère au dernier, en débordant un peu de chaque côté.
  const placeRail = () => {
    const marks = list.querySelectorAll(".timeline__mark");
    if (marks.length < 2) return;
    const box = list.getBoundingClientRect();
    const first = marks[0].getBoundingClientRect();
    const last = marks[marks.length - 1].getBoundingClientRect();
    const overhang = 28;
    railTop = first.top + first.height / 2 - box.top - overhang;
    railHeight = last.top + last.height / 2 - box.top + overhang - railTop;
    list.style.setProperty("--rail-x", `${first.left + first.width / 2 - box.left - 0.5}px`);
    list.style.setProperty("--rail-top", `${railTop}px`);
    list.style.setProperty("--rail-h", `${railHeight}px`);
    updateProgress();
  };

  // Part du filet déroulée : son extrémité suit un point situé aux trois quarts de l'écran.
  let animated = false;
  const updateProgress = () => {
    if (!animated || !railHeight) return;
    const top = list.getBoundingClientRect().top + railTop;
    const progress = Math.min(Math.max((innerHeight * 0.75 - top) / railHeight, 0), 1);
    list.style.setProperty("--rail-progress", progress.toFixed(4));
  };

  new ResizeObserver(placeRail).observe(list);
  document.addEventListener("langchange", placeRail);
  placeRail();

  if (reduce || !("IntersectionObserver" in window)) return;

  animated = true;
  list.classList.add("timeline--animated");
  updateProgress();

  let ticking = false;
  addEventListener("scroll", () => {
    if (ticking) return;
    ticking = true;
    requestAnimationFrame(() => {
      updateProgress();
      ticking = false;
    });
  }, { passive: true });

  const observer = new IntersectionObserver((entries) => {
    for (const entry of entries) {
      if (!entry.isIntersecting) continue;
      entry.target.classList.add("is-visible");
      observer.unobserve(entry.target);
    }
  }, { rootMargin: "0px 0px -18% 0px", threshold: 0.2 });
  items.forEach((item) => observer.observe(item));
}
