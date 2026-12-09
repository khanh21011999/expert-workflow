// Architecture rules for JavaScript/TypeScript (S7). Copy to .dependency-cruiser.cjs in your repo root
// and adjust the folder names to your layers. Install: npm i -D dependency-cruiser
// The quality gate runs: depcruise --config .dependency-cruiser.cjs <SOURCE_PATHS>
module.exports = {
  forbidden: [
    {
      name: "no-circular",
      comment: "Circular dependencies make modules impossible to understand or test in isolation (S7.3).",
      severity: "error",
      from: {},
      to: { circular: true },
    },
    {
      name: "domain-is-pure",
      comment: "Domain logic must not depend on infrastructure, frameworks or the UI (S7.1).",
      severity: "error",
      from: { path: "^src/domain" },
      to: { path: "^src/(infrastructure|api|ui|db)" },
    },
    {
      name: "application-not-to-delivery",
      comment: "Use cases must not depend on how they are delivered (HTTP handlers, UI).",
      severity: "error",
      from: { path: "^src/application" },
      to: { path: "^src/(api|ui)" },
    },
    {
      name: "no-test-code-in-production",
      severity: "error",
      from: { pathNot: "\\.(test|spec)\\.[jt]sx?$" },
      to: { path: "\\.(test|spec)\\.[jt]sx?$" },
    },
    {
      name: "not-to-dev-dependencies",
      comment: "Production code must not import packages that are only devDependencies.",
      severity: "error",
      from: { path: "^src", pathNot: "\\.(test|spec)\\.[jt]sx?$" },
      to: { dependencyTypes: ["npm-dev"] },
    },
  ],
  options: {
    doNotFollow: { path: "node_modules" },
    tsPreCompilationDeps: true,
  },
};
