#ifndef TRACKPAD_BRIDGE_H
#define TRACKPAD_BRIDGE_H
#include <stdbool.h>
#include <stdint.h>

typedef struct {
    int32_t id;
    float x, y, major;
} GWContact;

typedef void (*GWFrameHandler)(uintptr_t device, const GWContact *contacts,
    int count, double time, double width, double height, uint64_t generation);

int GWStartTrackpads(void (*notify)(void), uint64_t generation);
bool GWTrackpadsNeedReconnect(void);
void GWDrainTrackpadFrames(GWFrameHandler handler);
void GWStopTrackpads(void);
int GWReadBrightness(uint32_t display, float *value);
int GWWriteBrightness(uint32_t display, float value);
#endif
