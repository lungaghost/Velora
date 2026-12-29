-- VELORA Admin & Staff Foundation — Migration 2
-- Run after the existing VELORA schema and Upgrade 1.
-- Adds secure administrator-controlled staff assignment and scoped read access.
-- Does not delete or rewrite marketplace orders, products, payments, or ledger entries.

CREATE OR REPLACE FUNCTION public.admin_set_staff_access(
  p_user_id uuid,
  p_staff_role text
)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_actor_role text;
  v_target_role text;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  SELECT account_role
    INTO v_actor_role
  FROM public.profiles
  WHERE id = auth.uid();

  IF v_actor_role IS DISTINCT FROM 'admin' THEN
    RAISE EXCEPTION 'Administrator privileges required';
  END IF;

  IF p_staff_role NOT IN (
    'catalogue_manager',
    'order_manager',
    'support_agent',
    'finance_viewer'
  ) THEN
    RAISE EXCEPTION 'Invalid staff role';
  END IF;

  SELECT account_role
    INTO v_target_role
  FROM public.profiles
  WHERE id = p_user_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Target account not found';
  END IF;

  IF v_target_role = 'admin' THEN
    RAISE EXCEPTION 'Administrator accounts cannot be changed through staff management';
  END IF;

  IF v_target_role NOT IN ('customer', 'staff') THEN
    RAISE EXCEPTION 'Only customer accounts can be assigned staff access';
  END IF;

  UPDATE public.profiles
  SET account_role = 'staff',
      staff_role = p_staff_role,
      updated_at = now()
  WHERE id = p_user_id;

  RETURN 'Staff access assigned: ' || p_staff_role;
END;
$$;

REVOKE ALL ON FUNCTION public.admin_set_staff_access(uuid, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_set_staff_access(uuid, text) TO authenticated;

-- Avoid recursive RLS evaluation when administrators open the account directory.
CREATE OR REPLACE FUNCTION public.velora_is_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid() AND account_role = 'admin'
  );
$$;
REVOKE ALL ON FUNCTION public.velora_is_admin() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.velora_is_admin() TO authenticated;

DROP POLICY IF EXISTS "Admins can view all profiles" ON public.profiles;
CREATE POLICY "Admins can view all profiles"
ON public.profiles FOR SELECT
USING (public.velora_is_admin());

-- Staff permissions are read-only and limited by assigned role.
-- Existing admin and owner policies remain in place; PostgreSQL combines SELECT policies with OR.

DROP POLICY IF EXISTS "VELORA catalogue staff read products" ON public.products;
CREATE POLICY "VELORA catalogue staff read products"
ON public.products FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.account_role = 'staff'
      AND p.staff_role = 'catalogue_manager'
  )
);

DROP POLICY IF EXISTS "VELORA order staff read customer orders" ON public.customer_orders;
CREATE POLICY "VELORA order staff read customer orders"
ON public.customer_orders FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.account_role = 'staff'
      AND p.staff_role IN ('order_manager', 'support_agent')
  )
);

DROP POLICY IF EXISTS "VELORA order staff read seller orders" ON public.seller_orders;
CREATE POLICY "VELORA order staff read seller orders"
ON public.seller_orders FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.account_role = 'staff'
      AND p.staff_role IN ('order_manager', 'support_agent')
  )
);

DROP POLICY IF EXISTS "VELORA order staff read order items" ON public.order_items;
CREATE POLICY "VELORA order staff read order items"
ON public.order_items FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.account_role = 'staff'
      AND p.staff_role IN ('order_manager', 'support_agent')
  )
);

SELECT 'VELORA admin and staff foundation installed' AS status;
