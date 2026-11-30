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

static void test_file_path_normalize(void) {
  char out_buf[PATH_MAX];

  const char *s1 = "/home/user//./docs/../pics";
  const char *s1_expected = "/home/user/pics";

  const char *s2 = "/..";
  const char *s2_expected = "/";

  file_path_normalize(s1, out_buf);
  printf("%s\n", out_buf);
  assert(strcmp(out_buf, s1_expected) == 0);

  file_path_normalize(s2, out_buf);
  printf("%s\n", out_buf);
  assert(strcmp(out_buf, s2_expected) == 0);

  printf("----------test_file_path_normalize: SUCCESS----------\n");
}

int main(void) {
  test_span_stack();
  test_file_path_normalize();
}
