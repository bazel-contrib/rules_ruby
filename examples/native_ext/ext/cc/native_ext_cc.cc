// ruby.h includes ruby/backward/cxxanyargs.hpp in C++.
#include "ruby.h"

extern "C" RUBY_FUNC_EXPORTED void
Init_native_ext_cc(void)
{
  rb_define_module("NativeExtCc");
}
