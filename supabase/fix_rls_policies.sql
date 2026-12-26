-- ==============================================================================
-- AUCTION ARENA: RLS POLICY FIX FOR LIVE AUCTION
-- Run this in your Supabase SQL Editor:
-- https://supabase.com/dashboard/project/rihawyicuwjmrwhcjisv/sql/new
-- ==============================================================================

-- 1. Enable Full Auction Lot Management (Fixes "violates row-level security policy for table auction_lots")
DROP POLICY IF EXISTS "lots_insert" ON public.auction_lots;
DROP POLICY IF EXISTS "lots_update" ON public.auction_lots;
DROP POLICY IF EXISTS "lots_delete" ON public.auction_lots;

CREATE POLICY "lots_insert" ON public.auction_lots FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "lots_update" ON public.auction_lots FOR UPDATE TO authenticated USING (true);
CREATE POLICY "lots_delete" ON public.auction_lots FOR DELETE TO authenticated USING (true);

-- 2. Enable Squad Pick Management (For recording won lots to team squads)
DROP POLICY IF EXISTS "picks_insert" ON public.squad_picks;
DROP POLICY IF EXISTS "picks_update" ON public.squad_picks;
DROP POLICY IF EXISTS "picks_delete" ON public.squad_picks;

CREATE POLICY "picks_insert" ON public.squad_picks FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "picks_update" ON public.squad_picks FOR UPDATE TO authenticated USING (true);
CREATE POLICY "picks_delete" ON public.squad_picks FOR DELETE TO authenticated USING (true);

-- 3. Enable Unsold Selections Management (For unsold nomination round)
DROP POLICY IF EXISTS "unsold_selections_insert" ON public.unsold_selections;
DROP POLICY IF EXISTS "unsold_selections_delete" ON public.unsold_selections;

CREATE POLICY "unsold_selections_insert" ON public.unsold_selections FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "unsold_selections_delete" ON public.unsold_selections FOR DELETE TO authenticated USING (true);

-- Done! Once executed, the mobile app will be able to start auctions, place bids, sell lots, and run unsold rounds seamlessly.
