---
name: Modern Academic Flux
colors:
  surface: '#f8f9ff'
  surface-dim: '#cbdbf5'
  surface-bright: '#f8f9ff'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#eff4ff'
  surface-container: '#e5eeff'
  surface-container-high: '#dce9ff'
  surface-container-highest: '#d3e4fe'
  on-surface: '#0b1c30'
  on-surface-variant: '#404849'
  inverse-surface: '#213145'
  inverse-on-surface: '#eaf1ff'
  outline: '#707979'
  outline-variant: '#c0c8c9'
  surface-tint: '#37656b'
  primary: '#003034'
  on-primary: '#ffffff'
  primary-container: '#14474c'
  on-primary-container: '#85b4ba'
  inverse-primary: '#9fcfd4'
  secondary: '#00677f'
  on-secondary: '#ffffff'
  secondary-container: '#00d2ff'
  on-secondary-container: '#00566a'
  tertiary: '#00312c'
  on-tertiary: '#ffffff'
  tertiary-container: '#004943'
  on-tertiary-container: '#00c1b2'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#bbebf1'
  primary-fixed-dim: '#9fcfd4'
  on-primary-fixed: '#002023'
  on-primary-fixed-variant: '#1c4d52'
  secondary-fixed: '#b6ebff'
  secondary-fixed-dim: '#47d6ff'
  on-secondary-fixed: '#001f28'
  on-secondary-fixed-variant: '#004e60'
  tertiary-fixed: '#61f9e9'
  tertiary-fixed-dim: '#3adccc'
  on-tertiary-fixed: '#00201d'
  on-tertiary-fixed-variant: '#005049'
  background: '#f8f9ff'
  on-background: '#0b1c30'
  surface-variant: '#d3e4fe'
typography:
  h1:
    fontFamily: Lexend
    fontSize: 32px
    fontWeight: '700'
    lineHeight: 40px
    letterSpacing: -0.02em
  h2:
    fontFamily: Lexend
    fontSize: 24px
    fontWeight: '600'
    lineHeight: 32px
    letterSpacing: -0.01em
  h3:
    fontFamily: Lexend
    fontSize: 20px
    fontWeight: '600'
    lineHeight: 28px
  body-lg:
    fontFamily: Inter
    fontSize: 18px
    fontWeight: '400'
    lineHeight: 28px
  body-md:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
  label-md:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '600'
    lineHeight: 20px
  caption:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '500'
    lineHeight: 16px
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
  sm: 12px
  md: 16px
  lg: 24px
  xl: 32px
  container-margin: 20px
  gutter: 16px
---

## Brand & Style

The brand identity centers on "Sophisticated Gamification." It balances the high-energy excitement of live competition with the focused calm of a premium educational tool. The personality is encouraging, clear, and intellectually stimulating without being intimidating.

This design system utilizes a **Soft Minimalism** style. It leverages heavy whitespace and a refined color palette to reduce cognitive load, while using "squishy" high-radius components and vibrant gradients to maintain student engagement. The result is a UI that feels like a high-end consumer app rather than a legacy learning management system.

## Colors

The palette is anchored by a deep, scholarly **Dark Green (#14474C)**, providing the "Professional" weight of the brand. This is contrasted by energetic **Turquoise and Blue gradients** used exclusively for interactive elements, progress indicators, and "Live" states. 

- **Primary:** Reserved for headers, primary buttons, and critical branding.
- **Secondary Gradients:** Used to draw the eye toward actions (Start Quiz, Submit, Join).
- **Functional Colors:** Success (Emerald), Error (Rose), and Warning (Amber) should be desaturated to fit the "Soft UI" aesthetic.
- **Neutrals:** A cool-toned slate palette ensures the dark green doesn't feel overly muddy.

## Typography

This design system uses **Lexend** for headings due to its specific design for reading proficiency and its friendly, rhythmic character. It provides the "Fun" element of the brand. **Inter** is used for all body text and UI labels to ensure maximum legibility at small scales on mobile devices.

Maintain a clear hierarchy by using font-weight rather than just size. Headlines should feel "bouncy" and approachable, while body text remains utilitarian and clean.

## Layout & Spacing

The layout follows a **Fluid Grid** model optimized for handheld use. The 8pt rhythm is strictly enforced to maintain visual harmony. 

- **Margins:** A standard 20px side margin provides "Airy" spacing, preventing the UI from feeling cramped during high-pressure quiz moments.
- **Vertical Rhythm:** Use 24px (lg) or 32px (xl) between major logical sections to give the content room to breathe.
- **Touch Targets:** Minimum touch target size is 48x48px, following mobile-first best practices.

## Elevation & Depth

Visual hierarchy is established through **Ambient Shadows** and **Tonal Layering**. Avoid harsh black shadows; instead, use shadows tinted with the primary color at extremely low opacity (4-8%).

- **Level 0 (Flat):** Background and non-interactive surfaces.
- **Level 1 (Soft):** Default card state. Y: 2, Blur: 8, Spread: 0, Color: #14474C (Opacity 0.05).
- **Level 2 (Floating):** Active/Pressed cards or Modals. Y: 8, Blur: 16, Color: #14474C (Opacity 0.1).
- **Depth Metaphor:** Elements that are "more important" or "closer to the student" sit higher on the Z-axis with larger, softer blurs.

## Shapes

The shape language is defined by high roundedness to evoke a sense of safety and friendliness. 

- **Cards & Containers:** Use a 20px radius (`large`) as the standard.
- **Buttons:** Fully rounded "pill" shapes are preferred for primary actions to distinguish them from content containers.
- **Inputs:** Use 12px (`default`) to maintain a slightly more structured look for data entry.
- **Consistency:** Avoid mixing sharp corners with rounded ones; even image containers should inherit the container's radius.

## Components

### Buttons
- **Primary:** Pill-shaped, gradient background (Turquoise-Blue), white text, subtle elevation.
- **Secondary:** White background, Primary color border (2px), Primary color text.
- **Ghost:** No background or border, Primary color text, used for less critical actions.

### Cards
- Standard quiz cards use Level 1 Elevation.
- Interactive "Answer" cards use a thicker 3px bottom border (Skeuomorphic hint) to indicate they are pressable buttons.

### Inputs & Selection
- **Text Fields:** Light gray fill (#F1F5F9), no border unless focused. Focused state uses a 2px Turquoise border.
- **Checkboxes/Radios:** Large, high-contrast circles/squares with a 4px inner padding when selected.

### Progress & Feedback
- **Progress Bars:** Thick (12px), rounded caps, using the secondary gradient.
- **Chips:** Small, pill-shaped labels with a light tint of the primary color (#14474C at 10% opacity) and dark text.

### Live Specifics
- **Live Indicator:** A pulse animation on a small turquoise dot next to a "Live" label in Lexend Bold.
- **Leaderboard Rows:** Alternating soft-tinted backgrounds with the student's own name highlighted in the primary dark green.