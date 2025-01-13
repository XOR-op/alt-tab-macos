# AeroSpace workspace badges

In Thumbnails and Titles, a solid, rounded badge occupies the upper-right end of the title row. The row
mirrors in right-to-left layouts. The existing Space-label visibility rules and all-Spaces star
still apply. App Icons has no status row.

- The badge measures up to four Swift characters in bold rounded type. A single digit fits a square.
  Longer names keep the full workspace name in the tooltip. An unmapped window shows a neutral
  `N/A`. Sorting and grouping use the original workspace name.
- The small badge is 18 pt tall. Medium and large use 23 pt. The badge stays centered on the header
  without moving the thumbnail. A narrow tile gives up title space, then the gap beside the badge,
  then compresses the status row to fit between the app icon and the tile edge.
- Workspace colors come from all IDs in the latest accepted AeroSpace window list. In sorted name
  order, each ID takes its preferred color or the next unused color. After ten colors, IDs reuse
  their preferred color. Adding or removing a workspace can reassign a colliding color. Filtering,
  reordering and switching between windows in the same list cannot.
- Dark panels use bright fills with dark text. Light panels use deeper fills with white text.
  A recycled tile must reflect the current ID, theme and resolved size, including Auto changes.

## Manual checks

Enable Space number labels and cycle across windows in `1`, `10`, `DEV` and `WORK`. Check a minimized
window and hover both the minus icon and the ID. Each tooltip should match its own target.
Switch between light and dark, search down to a single window, then clear the search. Check that
the ID sits inside the focus ring and the title truncates before the badge. Hide labels and confirm
the title reclaims the space.
