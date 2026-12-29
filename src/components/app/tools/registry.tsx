/**
 * Which tool stands where. A tool is drawn only when the package table of the database says that this company has one of its parts;
 * what a company does not have is not listed anywhere (his 29 Dec 2026 07:14 word: no lock sign).
 */
import { lazy, Suspense, type ComponentType } from "react";
import { Link } from "@tanstack/react-router";

import { UpgradeOffer } from "@/components/app/UpgradeOffer";
import { usePack } from "@/lib/tool-doors";
import { offerFor, type OfferKey } from "@/lib/upgrade-offer";

type Tool = { key: string; label: string; group: string; needs: string[]; view: ComponentType; offer?: OfferKey };
const money = () => import("./crm-money"), follow = () => import("./crm-follow"), care = () => import("./crm-care"), nums = () => import("./crm-numbers"), org = () => import("./org-tools");
const L = <M,>(m: () => Promise<M>, k: keyof M) => lazy(async () => ({ default: (await m())[k] as ComponentType }));

export const CRM_TOOLS: Tool[] = [
  { key: "centre", label: "Command centre", group: "Today", needs: ["crm.team_activity_feed_who_did_what_when"], view: L(care, "Centre") },
  { key: "reminders", label: "Reminders", group: "Today", needs: ["crm.follow_up_reminders_per_contact_and_per"], view: L(care, "Reminders") },
  { key: "timeline", label: "Client timeline", group: "Today", needs: ["crm.360_contact_timeline_every_email_note_and"], view: L(care, "Timeline") },
  { key: "search", label: "Search", group: "Today", needs: ["crm.search_across_contacts_deals_emails_and_notes"], view: L(care, "Search") },
  { key: "quotes", label: "Quotes and signing", group: "Sell", needs: ["crm.quote_and_proposal_builder_branded_linked_to"], view: L(money, "Quotes") },
  { key: "invoices", label: "Invoices", group: "Sell", needs: ["crm.invoicing_create_and_send_invoices_straight_from"], view: L(money, "Invoices"), offer: "invoices" },
  { key: "client-page", label: "Client page", group: "Sell", needs: ["crm.client_portal_clients_sign_in_to_see"], view: L(money, "ClientPage"), offer: "client-page" },
  { key: "views", label: "Saved views", group: "Sell", needs: ["crm.advanced_filters_and_saved_views_on_the"], view: L(nums, "Views") },
  { key: "lists", label: "Smart lists", group: "Follow up", needs: ["crm.smart_segments_auto_updating_contact_lists_by"], view: L(follow, "Lists") },
  { key: "forms", label: "Web forms", group: "Follow up", needs: ["crm.form_auto_responder_emails"], view: L(nums, "Forms") },
  { key: "templates", label: "Templates", group: "Follow up", needs: ["crm.email_templates_with_merge_fields_name_company"], view: L(money, "Texts") },
  { key: "sequences", label: "Sequences", group: "Follow up", needs: ["crm.email_sequences_automated_drip_campaigns_on_a"], view: L(follow, "Sequences") },
  { key: "campaigns", label: "Campaigns", group: "Follow up", needs: ["crm.bulk_email_send_to_segments"], view: L(follow, "Campaigns") },
  { key: "rules", label: "Rules", group: "Follow up", needs: ["crm.if_then_automation_builder_if_deal_idle"], view: L(follow, "Rules") },
  { key: "cases", label: "Support cases", group: "Team", needs: ["crm.support_ticketing_built_into_the_same_contact"], view: L(care, "Cases") },
  { key: "shared-inbox", label: "Shared inbox", group: "Team", needs: ["crm.shared_team_inbox_assign_incoming_emails_like"], view: L(care, "SharedMail") },
  { key: "teams", label: "Teams and turns", group: "Team", needs: ["crm.round_robin_email_assignment_to_team_members"], view: L(follow, "Turns") },
  { key: "limits", label: "Time limits and points", group: "Team", needs: ["crm.sla_timers_on_deals_and_tickets_breach", "crm.manual_lead_scoring_assign_points_by_industry"], view: L(follow, "Waits") },
  { key: "rights", label: "Who sees what", group: "Team", needs: ["crm.user_roles_admin_manager_team_member"], view: L(nums, "SeesWhat") },
  { key: "numbers", label: "Numbers", group: "Numbers", needs: ["crm.basic_dashboard_open_deals_won_deals_pipeline"], view: L(nums, "Numbers") },
  { key: "own-reports", label: "Own reports", group: "Numbers", needs: ["crm.custom_report_builder_drag_the_fields_you"], view: L(nums, "Reports") },
  { key: "objects", label: "Own objects", group: "Numbers", needs: ["crm.custom_objects_track_anything_beyond_contacts_and"], view: L(nums, "Objects") },
  { key: "export", label: "Export", group: "Numbers", needs: ["crm.export_contacts_deals_and_reports_to_csv"], view: L(nums, "Export") },
];
export const ORG_TOOLS: Tool[] = [
  { key: "data", label: "Data and uptime", group: "", needs: ["crm.full_crm_with_unlimited_contacts_and_companies"], view: L(org, "Place") },
  { key: "api", label: "API keys", group: "", needs: ["crm.api_access_connect_anexomail_to_any_tool"], view: L(org, "Keys") },
  { key: "events", label: "Event calls", group: "", needs: ["crm.events_fire_events_to_your_systems_on"], view: L(org, "Events") },
  { key: "networks", label: "Office networks", group: "", needs: ["enterprise.ip_allowlisting_access_only_from_your_office"], view: L(org, "Networks") },
  { key: "keeping", label: "Keeping and hold", group: "", needs: ["enterprise.custom_data_retention_policies_per_folder_and", "enterprise.legal_hold_lock_records_from_deletion_during"], view: L(org, "Keeping") },
  { key: "companies", label: "Companies", group: "", needs: ["enterprise.multi_domain_management_one_account_many_companies"], view: L(org, "Companies") },
];
export function useTools(all: Tool[]) {
  const p = usePack();
  // two tools stand in the list for a smaller company too and open the offer (his 29 Dec 2026 13:39 word); nothing else is listed and nothing has a lock sign
  return all.filter((t) => t.needs.some((n) => p.has(n)) || (t.offer && offerFor(t.offer, p.data?.plan)));
}
export function ToolView({ all, name, home }: { all: Tool[]; name: string; home: "/app/crm" | "/app/org" }) {
  const p = usePack(), t = all.find((x) => x.key === name), mine = t && t.needs.some((n) => p.has(n));
  const note = (w: string) => <div className="mx-auto w-full max-w-6xl p-ax-5 text-[14px] text-foreground"><p role="status">{w}</p>{!p.isPending ? <Link to={home} className="ax-tap mt-3 inline-flex font-semibold underline">Go back</Link> : null}</div>;
  if (p.isPending) return note("Loading…");
  if (p.isError) return note("This could not be read right now. Please try again.");
  if (t?.offer && !mine && offerFor(t.offer, p.data?.plan)) return <div className="mx-auto w-full max-w-6xl p-ax-5"><h1 className="mb-ax-4 text-[22px] font-bold text-foreground">{t.label}</h1><UpgradeOffer what={t.offer} /></div>;
  if (!t || !mine) return note("There is no page with this name.");
  const V = t.view;
  return <Suspense fallback={note("Loading…")}><V /></Suspense>;
}
