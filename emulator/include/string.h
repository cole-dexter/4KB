// Only libc operation used by the chips headers. Wasm bulk memory fill.
#pragma once
#define memset __builtin_memset
