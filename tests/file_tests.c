#include "file.h"
#include "lib.h"
#include <assert.h>
#include <linux/limits.h>
#include <stdio.h>
#include <string.h>

static void test_span_stack(void) {
  SpanStack stack = {0};

  Span s = { .data = "", .len = 0 };
  span_stack_push(&stack, s);
  assert(stack.len == 1);

  s = (Span){ .data = "test", .len = 4 };
  span_stack_push(&stack, s);
  assert(stack.len == 2);

  span_stack_pop(&stack);
  assert(stack.len == 1);

  span_stack_pop(&stack);
  assert(stack.len == 0);

  span_stack_pop(&stack);
  assert(stack.len == 0);

  printf("----------test_span_stack: SUCCESS----------\n");
}

static void test_file_path_normalize_expected(const char *s, const char *expected) {
  char s_buf[PATH_MAX];
  file_path_lexical_clean(s, s_buf);
  assert(strcmp(s_buf, expected) == 0);
}
static void test_file_path_normalize(void) {
  test_file_path_normalize_expected("/home//user/.docs/../pics", "/home/user/pics");
  test_file_path_normalize_expected("/..", "/");
  test_file_path_normalize_expected("/../home", "/home");
  test_file_path_normalize_expected("/../home/../", "/");
  printf("----------test_file_path_normalize: SUCCESS----------\n");
}

int main(void) {
  test_span_stack();
  test_file_path_normalize();
}
