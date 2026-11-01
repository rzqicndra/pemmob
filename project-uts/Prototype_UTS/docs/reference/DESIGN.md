---
name: DonorDarah Design System
colors:
  surface: '#f9f9ff'
  surface-dim: '#d9d9e0'
  surface-bright: '#f9f9ff'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f3f3fa'
  surface-container: '#ededf4'
  surface-container-high: '#e7e8ee'
  surface-container-highest: '#e2e2e9'
  on-surface: '#191c20'
  on-surface-variant: '#584141'
  inverse-surface: '#2e3035'
  inverse-on-surface: '#f0f0f7'
  outline: '#8c7071'
  outline-variant: '#e0bfbf'
  surface-tint: '#af2c3d'
  primary: '#76001c'
  on-primary: '#ffffff'
  primary-container: '#991b2f'
  on-primary-container: '#ffaaad'
  inverse-primary: '#ffb3b4'
  secondary: '#b71e34'
  on-secondary: '#ffffff'
  secondary-container: '#fd5461'
  on-secondary-container: '#5b0011'
  tertiary: '#6f1324'
  on-tertiary: '#ffffff'
  tertiary-container: '#8e2b39'
  on-tertiary-container: '#ffaaaf'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#ffdada'
  primary-fixed-dim: '#ffb3b4'
  on-primary-fixed: '#40000b'
  on-primary-fixed-variant: '#8d1128'
  secondary-fixed: '#ffdad9'
  secondary-fixed-dim: '#ffb3b3'
  on-secondary-fixed: '#400009'
  on-secondary-fixed-variant: '#920021'
  tertiary-fixed: '#ffdadb'
  tertiary-fixed-dim: '#ffb2b7'
  on-tertiary-fixed: '#40000d'
  on-tertiary-fixed-variant: '#832332'
  background: '#f9f9ff'
  on-background: '#191c20'
  surface-variant: '#e2e2e9'
typography:
  page-title:
    fontFamily: Plus Jakarta Sans
    fontSize: 34px
    fontWeight: '700'
    lineHeight: 42px
    letterSpacing: -0.02em
  page-title-mobile:
    fontFamily: Plus Jakarta Sans
    fontSize: 28px
    fontWeight: '700'
    lineHeight: 36px
    letterSpacing: -0.01em
  section-title:
    fontFamily: Plus Jakarta Sans
    fontSize: 22px
    fontWeight: '600'
    lineHeight: 30px
  card-title:
    fontFamily: Plus Jakarta Sans
    fontSize: 18px
    fontWeight: '600'
    lineHeight: 24px
  body-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
  body-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
  label-caps:
    fontFamily: Plus Jakarta Sans
    fontSize: 12px
    fontWeight: '700'
    lineHeight: 16px
    letterSpacing: 0.05em
  button-text:
    fontFamily: Plus Jakarta Sans
    fontSize: 15px
    fontWeight: '600'
    lineHeight: 20px
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  base: 8px
  xs: 4px
  sm: 8px
  md: 16px
  lg: 24px
  xl: 32px
  xxl: 48px
  container-max: 1200px
  gutter: 24px
  margin-mobile: 16px
---

## Brand & Style

The design system is anchored in the principles of **Reliability, Compassion, and Clarity**. As a platform dedicated to blood donation management in Indonesia, the UI must balance the urgency of healthcare with a calming, human-centric interface that encourages repeat donations and builds trust between donors and institutions.

The aesthetic follows a **Modern Corporate** approach with a humanist touch. It prioritizes information density and legibility over decorative trends. By utilizing a structured grid and a restrained color application, the system ensures that critical data (blood types, stock levels, and appointment times) is never obscured. The emotional response should be one of "quiet efficiency"—the user feels they are in a professional environment that values their time and their contribution.

- **Minimalist Structure:** Heavy use of purposeful whitespace to reduce cognitive load during the donation registration process.
- **Humanist Tone:** Softened by warm neutrals and rounded geometry to avoid a "cold" clinical feel.
- **Intentionality:** Every red element signifies identity or action, never decoration.

## Colors

The palette is designed to communicate healthcare authority while remaining approachable. 

- **Primary Red Palette:** `#991B2F` (Deep Red) is used for brand identity and primary navigation elements. `#C52A3D` (Action Red) is reserved for primary buttons and interactive states.
- **Functional Surfaces:** The system utilizes `Warm Ivory (#FAF9F7)` as the primary background color to reduce eye strain compared to pure white, while `Pure Surface (#FFFFFF)` is used for cards and modals to create subtle elevation.
- **Typography:** `Dark Charcoal (#24262B)` provides high-contrast legibility for body text, while `Secondary Text (#62666F)` is used for metadata and labels.
- **Semantic Feedback:** Success, Warning, and Info colors are muted and professional, paired with soft background tints for status banners and badges.

## Typography

This design system utilizes **Plus Jakarta Sans** for all levels of the hierarchy. As a modern humanist sans-serif, it offers the perfect balance between professional geometry and friendly curves.

- **Headlines:** Use a slightly tighter letter-spacing for the `page-title` to maintain a strong visual anchor.
- **Body Text:** The standard reading size is set to `16px` for web and `14px` for dense data views or mobile devices.
- **Hierarchy:** Maintain clear vertical rhythm by ensuring line heights are consistently 1.5x the font size for body copy.
- **Localization:** Ensure all typography accounts for Indonesian language length, which can be 10-15% longer than English counterparts in UI labels.

## Layout & Spacing

The design system is built on a strict **8-point grid system**. All margins, paddings, and component heights must be multiples of 8 (or 4 for micro-adjustments).

- **Grid Strategy:** A 12-column fluid grid is used for desktop (breakpoint > 1024px) with a 24px gutter. For mobile, a 4-column grid with 16px margins is standard.
- **Content Max-Width:** To ensure readability of medical forms and information, the main content area is capped at 1200px.
- **Vertical Spacing:** Use `48px (xxl)` between major page sections and `24px (lg)` between related card groups to maintain an open, trustworthy feel.

## Elevation & Depth

This design system avoids heavy shadows and floating effects in favor of **Tonal Layers** and **Low-Contrast Outlines**.

- **Level 0 (Base):** The `Warm Ivory` background.
- **Level 1 (Cards/Surface):** Pure White surfaces with a 1px border in `#E6E3DF`. No shadow is used for static cards.
- **Level 2 (Interactive):** When a card or element is hovered, apply a very soft, diffused shadow: `0 4px 12px rgba(36, 38, 43, 0.05)`.
- **Level 3 (Modals/Overlays):** Used for critical alerts or registration forms. Use a slightly deeper shadow: `0 12px 32px rgba(36, 38, 43, 0.1)`.

Depth is primarily communicated through the contrast between the ivory background and the white card surfaces, emphasizing a flat, organized architecture.

## Shapes

The shape language is "Soft-Rounded," avoiding the sharpness of clinical software while remaining more structured than a consumer social app.

- **Cards:** Defined by a generous `16px` radius to evoke a friendly, welcoming presence.
- **Interactive Elements:** Buttons and input fields use a `12px` radius. This distinct difference from cards helps users identify interactive zones.
- **Status Badges:** Use a full `Pill` (9999px) radius. This organic shape helps badges stand out against the more rectangular cards and buttons.

## Components

### Buttons
- **Primary:** Background `#C52A3D`, Text `#FFFFFF`. Solid fill, no gradient.
- **Secondary:** Background `#FFFFFF`, Border 1.5px `#E6E3DF`, Text `#24262B`.
- **Ghost:** No background, Text `#991B2F`. Used for low-priority actions like "Cancel" or "View Details."

### Input Fields
- **Default State:** White background, 1px border `#E6E3DF`, 12px radius. 
- **Focus State:** 1.5px border `#356AA0` (Information Blue) with a subtle 2px outer glow of the same color at 10% opacity.
- **Labels:** Always placed above the field in `body-sm` bold.

### Cards
- White background, 16px radius, 1px border `#E6E3DF`. 
- Padding should be consistently 24px on all sides for content clarity.

### Status Badges (Pills)
- **Success:** Background `#EAF7F0`, Text `#257A57`.
- **Pending/Warning:** Background `#FFF4DE`, Text `#B86E12`.
- **Critical/Blood Type:** Background `#FCEDEF`, Text `#991B2F`.

### Icons
- Use professional, 24px stroke-based line icons. 
- Stroke weight should be 1.5px or 2px to match the weight of the Plus Jakarta Sans typeface.