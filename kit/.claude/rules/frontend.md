---
paths:
  - "**/*.tsx"
  - "**/*.jsx"
  - "**/*.vue"
  - "**/*.svelte"
  - "**/*.css"
  - "**/*.scss"
---
# Frontend rules
- Reuse the project's existing components and design tokens before creating new ones.
- Every data-driven view handles loading, empty and error states.
- Accessibility: semantic elements, labels on inputs, alt text on images, keyboard access, visible focus.
- No hard-coded user-facing text if the project uses i18n.
- Keep state as local as possible; follow the project's state-management pattern for shared state.
- No inline styles or one-off colors when the design system has a token for it.
- Avoid unnecessary re-renders and heavy imports in hot paths.
