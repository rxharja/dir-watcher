#ifndef LIB
#define LIB

#include <linux/limits.h>
#include <stddef.h>
#include <stdbool.h>

typedef struct {
  const char *data;
  size_t len;
} Span;

#define SPAN_STACK_MAX (PATH_MAX / 2)

typedef struct {
  Span stack[SPAN_STACK_MAX];
  size_t len;
} SpanStack;

void span_stack_push(SpanStack *stack, const Span span);

void span_stack_pop(SpanStack *stack);

#endif // !LIB

