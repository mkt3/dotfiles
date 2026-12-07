#include <errno.h>
#include <limits.h>
#include <mach-o/dyld.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static const char site_lisp[] = "@siteLisp@";
static const char native_lisp[] = "@nativeLisp@";

static void executable_directory(char directory[PATH_MAX]) {
  /* Home Manager copies the app, so resolve its sibling at runtime. */
  char executable[PATH_MAX];
  uint32_t size = sizeof(executable);
  char *separator;

  if (_NSGetExecutablePath(executable, &size) != 0) {
    fprintf(stderr, "Emacs launcher path exceeds PATH_MAX\n");
    exit(EXIT_FAILURE);
  }
  if (realpath(executable, directory) == NULL) {
    perror("realpath");
    exit(EXIT_FAILURE);
  }
  separator = strrchr(directory, '/');
  if (separator == NULL) {
    fprintf(stderr, "Emacs launcher has no parent directory: %s\n", directory);
    exit(EXIT_FAILURE);
  }
  *separator = '\0';
}

static void bundle_path(char path[PATH_MAX], const char *directory,
                        const char *suffix) {
  int length = snprintf(path, PATH_MAX, "%s%s", directory, suffix);
  if (length < 0 || length >= PATH_MAX) {
    fprintf(stderr, "Emacs bundle path exceeds PATH_MAX\n");
    exit(EXIT_FAILURE);
  }
}

static const char *first_empty_component(const char *component) {
  while (*component != '\0' && *component != ':') {
    const char *separator = strchr(component, ':');
    if (separator == NULL) {
      return NULL;
    }
    component = separator + 1;
  }
  return component;
}

/* Match the load-path transformation performed by emacsWithPackages. */
static char *add_before_first_empty(const char *value, const char *addition) {
  size_t value_length;
  size_t addition_length = strlen(addition);
  size_t insertion;
  const char *empty;
  char *result;

  if (value == NULL) {
    value = "";
  }

  empty = first_empty_component(value);
  if (empty == NULL) {
    return strdup(value);
  }

  insertion = (size_t)(empty - value);
  value_length = strlen(value);
  result = malloc(value_length + addition_length + 2);
  if (result == NULL) {
    return NULL;
  }
  memcpy(result, value, insertion);
  memcpy(result + insertion, addition, addition_length);
  result[insertion + addition_length] = ':';
  memcpy(result + insertion + addition_length + 1, value + insertion,
         value_length - insertion + 1);
  return result;
}

static void set_load_path(const char *name, const char *addition) {
  char *value = add_before_first_empty(getenv(name), addition);
  if (value == NULL || setenv(name, value, 1) != 0) {
    perror(name);
    free(value);
    exit(EXIT_FAILURE);
  }
  free(value);
}

static void set_value(const char *name, const char *value) {
  if (setenv(name, value, 1) != 0) {
    perror(name);
    exit(EXIT_FAILURE);
  }
}

int main(int argc, char **argv) {
  char directory[PATH_MAX];
  char invocation_directory[PATH_MAX];
  char real_emacs[PATH_MAX];

  (void)argc;
  executable_directory(directory);
  bundle_path(real_emacs, directory, "/.Emacs-wrapped");
  bundle_path(invocation_directory, directory, "/");

  set_load_path("EMACSLOADPATH", site_lisp);
  set_load_path("EMACSNATIVELOADPATH", native_lisp);
  set_value("emacsWithPackages_siteLisp", site_lisp);
  set_value("emacsWithPackages_siteLispNative", native_lisp);
  set_value("emacsWithPackages_invocationDirectory", invocation_directory);
  set_value("emacsWithPackages_invocationName", "Emacs");

  argv[0] = (char *)real_emacs;
  execv(real_emacs, argv);
  fprintf(stderr, "failed to execute %s: %s\n", real_emacs, strerror(errno));
  return EXIT_FAILURE;
}
