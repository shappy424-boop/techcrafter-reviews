# Design Brief — Tech Review for AI Content Creators

## Direction
Professional tech publication aesthetic. Dark-mode optimized for technical credibility. Feature-rich product reviews with benchmarks, spec tables, and performance tier badges. Editorial blog section emphasizing rich typography and dense information. Comparison tools and detailed specifications build trust through transparency. Clean, undecorated interface inspired by tech media (AnandTech, Tom's Hardware) and SaaS dashboards (Linear, Stripe).

## Color Palette (OKLCH)
| Role | Light Mode | Dark Mode (Primary) | Hex (Approx) | Usage |
|------|-----------|---------------------|-------------|-------|
| Background | `0.99 0 0` | `0.145 0.014 260` | #1A1E2E / #FAFAFA | Page base |
| Foreground | `0.15 0.01 260` | `0.95 0.01 260` | #0F0F1E / #F5F5F5 | Body text, dense info |
| Primary (Cyan) | `0.45 0.2 265` | `0.75 0.15 190` | #2563EB / #00D9FF | Links, CTAs, highlights |
| Success (Green) | `0.55 0.18 150` | `0.65 0.18 145` | #22C55E / #4ADE80 | High-performance tier, active |
| Warning (Amber) | `0.7 0.15 85` | `0.75 0.15 85` | #F59E0B / #FBBF24 | Mid-range tier, caution |
| Destructive (Red) | `0.55 0.22 25` | `0.55 0.2 25` | #EF4444 / #FF6B6B | Power concerns, budget limit |

## Typography
- **Display**: Space Grotesk (700) — product names, blog titles, hero headlines
- **Body**: DM Sans (400/500) — product specs, descriptions, metadata
- **Mono**: Geist Mono (400) — power consumption (watts), VRAM, GPU model codes, benchmarks

## Shape Language
- Border radius: 12px (lg), 10px (md), 8px (sm) — clean, tech-forward
- Shadows: Layered elevation (shadow-md, shadow-lg) on cards; none on flat surfaces
- Spacing: 8px baseline (multiples of 8)

## Structural Zones
| Zone | Treatment | Elevation |
|------|-----------|----------|
| Header/Nav | Muted background, border-bottom, sticky top | None |
| Hero/Featured | Full-width carousel or grid, card elevations | Base+2 |
| Product Cards | Card background, border, hover highlight | +2 |
| Spec Tables | Alternating row backgrounds, monospace values | +1 |
| Blog Listing | Editorial card design, image placeholder, date/author | +2 |
| Blog Post | Typography-rich (prose), embedded images, code blocks | Base+1 |
| Admin Dashboard | Sidebar nav, form controls, upload zones | +2 |
| Footer | Muted background, border-top, low contrast | None |

## Component Patterns
- **Performance Tier Badges**: High (green), Mid (amber), Entry (muted), with semantic meaning
- **Spec Tables**: 3-4 columns (product names + specs), monospace numeric values, hover rows
- **Product Comparison**: Side-by-side or card grid, highlight winner/best-in-category per spec
- **Benchmark Display**: Metric label + numeric value (large, cyan accent), grid layout
- **Blog Post Card**: Image, title, date (mono), excerpt, author snippet, hover link highlight
- **Hero Carousel**: Featured products, large product image, title, key specs, link to detail
- **Blog Post Page**: Typography with prose plugin, image max-width 80ch, sidebar for categories/tags

## Motion
- Transitions: 300ms cubic-bezier(0.4, 0, 0.2, 1) on hover/active states
- Entrance: slideInUp 0.3s on product cards during page load
- Fade-in: 0.3s on lazy-loaded benchmark data
- No page transitions; instant navigation with fade-in
- Buttons: Opacity shift (90%) on hover, no scale

## Differentiation
Data-driven visual hierarchy using monospace accents for technical specs and numeric values. Performance tier badges (green/amber/muted) build credibility through transparent categorization. Spec tables and comparison grids emphasize accuracy and completeness — visual density signals expertise, not confusion. Blog typography uses serif/sans hierarchy for editorial professionalism.

## Constraints
- Mobile-first responsive (sm 640px, md 768px, lg 1024px, xl 1280px)
- AA+ contrast for all text/badges on backgrounds
- Spec and benchmark values always monospace
- No decorative gradients, blur, or particle effects
- Product images serve functional purpose (not decoration)
- Admin upload interface emphasizes clarity and file validation
