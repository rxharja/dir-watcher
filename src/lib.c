#include <assert.h>
#include "lib.h"

void span_stack_push(SpanStack *stack, const Span span) {
  assert(stack);
  assert(span.data);
  if (stack->len >= SPAN_STACK_MAX) return;
  stack->stack[stack->len++] = span;
}

void span_stack_pop(SpanStack *stack) {
  assert(stack);
  if (stack->len <= 0) return;
  stack->len--;
}
