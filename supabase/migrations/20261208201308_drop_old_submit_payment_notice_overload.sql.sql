/*
# Drop old 3-arg submit_payment_notice overload

The payment notice no longer takes a reference. The old
`submit_payment_notice(uuid, text, text)` overload (which required a
reference and rejected NULL) would still be callable and contradicts the
new name-only flow. This removes it so only the 2-arg version exists.

No data is touched; grants drop with the function.
*/

DROP FUNCTION IF EXISTS public.submit_payment_notice(uuid, text, text);
