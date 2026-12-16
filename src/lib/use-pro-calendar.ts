import { useAuth } from "@/lib/auth";
import { showCalendarRooms, showProCalendar, surfaceFromSession } from "@/lib/plan-surface";

/**
 * Calendar Pro tools (Overlap Matrix, Focus Ring, meeting cost) — Pro and above.
 * UI sirf aaina hai; asli rok server par (Rust `calendar.overlap`: feature_not_available).
 */
export function useProCalendar(): boolean {
  const { session, organisation } = useAuth();
  const { billed, kind } = surfaceFromSession(session?.user, organisation?.slug);
  return showProCalendar(billed, null, kind);
}

/** Rooms and resources — Business and above (his 16 Dec 2026 07:29 word: Basic and Pro do not get rooms). Server: rooms_core.rs. */
export function useCalendarRooms(): boolean {
  const { session, organisation } = useAuth();
  const { billed, kind } = surfaceFromSession(session?.user, organisation?.slug);
  return showCalendarRooms(billed, null, kind);
}
