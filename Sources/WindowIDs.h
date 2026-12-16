#pragma once
#include <CoreGraphics/CoreGraphics.h>

// Swift doesn't import CGWindowListCreate. Its CFArray contains raw window
// IDs, not objects. Do not bridge the elements to NSArray or NSNumber.
static inline CFArrayRef _Nullable SWCopyWindowIDs(void) CF_RETURNS_RETAINED {
    return CGWindowListCreate(kCGWindowListOptionOnScreenOnly |
                              kCGWindowListExcludeDesktopElements, kCGNullWindowID);
}
