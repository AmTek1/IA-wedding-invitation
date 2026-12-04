// Apparition douce au défilement des éléments marqués data-reveal
// (même mouvement que les illustrations de la frise du programme).

export function initReveal() {
  const targets = document.querySelectorAll("[data-reveal]");
  const reduce = matchMedia("(prefers-reduced-motion: reduce)").matches;
  if (!targets.length || reduce || !("IntersectionObserver" in window)) return;

  document.documentElement.classList.add("reveal-ready");
  const observer = new IntersectionObserver((entries) => {
    for (const entry of entries) {
      if (!entry.isIntersecting) continue;
      entry.target.classList.add("is-visible");
      observer.unobserve(entry.target);
    }
  }, { rootMargin: "0px 0px -12% 0px", threshold: 0.15 });
  targets.forEach((el) => observer.observe(el));
}
