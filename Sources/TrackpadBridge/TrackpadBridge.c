#include "TrackpadBridge.h"
#include <CoreFoundation/CoreFoundation.h>
#include <dlfcn.h>
#include <math.h>
#include <stddef.h>
#include <stdatomic.h>

typedef const void *Device;
typedef struct {
    unsigned char frameHeader[16];
    int32_t path;
    int32_t state;
    unsigned char identities[8];
    float x, y;
    unsigned char motionAndQuality[20];
    float major;
    unsigned char remaining[32];
} RawContact;

_Static_assert(sizeof(RawContact) == 96, "Unexpected contact layout");
_Static_assert(offsetof(RawContact, x) == 32, "Unexpected position offset");
_Static_assert(offsetof(RawContact, major) == 60, "Unexpected ellipse offset");

typedef void (*RawCallback)(Device, const RawContact *, int, double, int);
typedef void (*Registration)(Device, RawCallback);
typedef int (*DeviceOperation)(Device);

enum { deviceCapacity = 32, queueCapacity = 64, contactCapacity = 24 };

typedef struct {
    uint64_t generation;
    double time;
    int count;
    GWContact contacts[contactCapacity];
} Frame;

typedef struct {
    Device device;
    double width, height;
    _Atomic unsigned int readIndex, writeIndex;
    _Atomic bool writing;
    Frame frames[queueCapacity];
} Trackpad;

static CFArrayRef devices;
static void (*notifyFrames)(void);
static _Atomic uint64_t frameGeneration;
static Registration unregisterCallback;
static DeviceOperation stopDevice;
static bool (*isDeviceRunning)(Device);
static int expectedCount;
static Trackpad trackpads[deviceCapacity];
static _Atomic int startedCount;

static void receiveFrame(Device device, const RawContact *raw, int count, double time, int frameNumber) {
    uint64_t generation = atomic_load(&frameGeneration);
    if (!generation || count < 0 || count > contactCapacity) return;

    Trackpad *trackpad = NULL;
    int deviceCount = atomic_load(&startedCount);
    for (int i = 0; i < deviceCount; i++) {
        if (trackpads[i].device == device) {
            trackpad = &trackpads[i];
            break;
        }
    }
    if (!trackpad || atomic_exchange(&trackpad->writing, true)) return;

    unsigned int write = atomic_load_explicit(&trackpad->writeIndex, memory_order_relaxed);
    unsigned int read = atomic_load_explicit(&trackpad->readIndex, memory_order_acquire);
    if (write - read >= queueCapacity) {
        atomic_store(&trackpad->writing, false);
        return;
    }
    Frame *frame = &trackpad->frames[write % queueCapacity];
    frame->generation = generation;
    frame->time = time;
    frame->count = 0;
    for (int i = 0; raw && i < count; i++) {
        const RawContact *touch = raw + i;
        if ((touch->state == 3 || touch->state == 4) &&
            isfinite(touch->x) && isfinite(touch->y) && isfinite(touch->major) &&
            touch->x >= 0 && touch->x <= 1 && touch->y >= 0 && touch->y <= 1) {
            frame->contacts[frame->count++] = (GWContact){touch->path, touch->x, touch->y, touch->major};
        }
    }
    atomic_store_explicit(&trackpad->writeIndex, write + 1, memory_order_release);
    atomic_store(&trackpad->writing, false);
    notifyFrames();
}

void GWDrainTrackpadFrames(GWFrameHandler handler) {
    uint64_t generation = atomic_load(&frameGeneration);
    int deviceCount = atomic_load(&startedCount);
    for (int i = 0; i < deviceCount; i++) {
        Trackpad *trackpad = &trackpads[i];
        unsigned int read = atomic_load_explicit(&trackpad->readIndex, memory_order_relaxed);
        unsigned int write = atomic_load_explicit(&trackpad->writeIndex, memory_order_acquire);
        while (read != write) {
            Frame *frame = &trackpad->frames[read % queueCapacity];
            if (frame->generation == generation)
                handler((uintptr_t)trackpad->device, frame->contacts, frame->count, frame->time,
                    trackpad->width, trackpad->height, generation);
            atomic_store_explicit(&trackpad->readIndex, ++read, memory_order_release);
        }
    }
}

int GWStartTrackpads(void (*notify)(void), uint64_t generation) {
    GWStopTrackpads();
    static void *framework;
    if (!framework) framework = dlopen(
        "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_LAZY | RTLD_LOCAL);
    if (!framework) return 0;

    CFArrayRef (*listDevices)(void) = dlsym(framework, "MTDeviceCreateList");
    Registration registerCallback = dlsym(framework, "MTRegisterContactFrameCallback");
    unregisterCallback = dlsym(framework, "MTUnregisterContactFrameCallback");
    int (*startDevice)(Device, int) = dlsym(framework, "MTDeviceStart");
    stopDevice = dlsym(framework, "MTDeviceStop");
    isDeviceRunning = dlsym(framework, "MTDeviceIsRunning");
    int (*dimensions)(Device, int *, int *) = dlsym(framework, "MTDeviceGetSensorSurfaceDimensions");
    if (!listDevices || !registerCallback || !unregisterCallback || !startDevice || !stopDevice) return 0;

    devices = listDevices();
    if (!devices) return 0;
    if (!notifyFrames) notifyFrames = notify;
    atomic_store(&frameGeneration, generation);
    for (CFIndex i = 0; i < CFArrayGetCount(devices); i++) {
        int index = atomic_load(&startedCount);
        if (expectedCount >= deviceCapacity) break;
        Device device = CFArrayGetValueAtIndex(devices, i);
        int width = 0, height = 0;
        if (dimensions && (dimensions(device, &width, &height) != 0 || width < 5000 || height < 3000)) continue;
        expectedCount++;
        Trackpad *trackpad = &trackpads[index];
        trackpad->device = device;
        trackpad->width = width >= 5000 && width <= 30000 ? width / 100.0 : 125;
        trackpad->height = height >= 3000 && height <= 20000 ? height / 100.0 : 80;
        atomic_store(&trackpad->readIndex, 0);
        atomic_store(&trackpad->writeIndex, 0);
        atomic_store(&startedCount, index + 1);
        registerCallback(device, receiveFrame);
        if (startDevice(device, 0) != 0) {
            unregisterCallback(device, receiveFrame);
            atomic_store(&startedCount, index);
        }
    }
    return atomic_load(&startedCount);
}

bool GWTrackpadsNeedReconnect(void) {
    int count = atomic_load(&startedCount);
    if (count == 0 || count < expectedCount) return true;
    if (isDeviceRunning) {
        for (int i = 0; i < count; i++) {
            if (!isDeviceRunning(trackpads[i].device)) return true;
        }
    }
    return false;
}

void GWStopTrackpads(void) {
    expectedCount = 0;
    atomic_store(&frameGeneration, 0);
    if (!devices) return;
    int deviceCount = atomic_exchange(&startedCount, 0);
    for (int i = 0; i < deviceCount; i++) {
        unregisterCallback(trackpads[i].device, receiveFrame);
        stopDevice(trackpads[i].device);
    }
    CFRelease(devices);
    devices = NULL;
}

static void *displayServices(void) {
    static void *framework;
    if (!framework) framework = dlopen(
        "/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_LAZY | RTLD_LOCAL);
    return framework;
}

int GWReadBrightness(uint32_t display, float *value) {
    void *framework = displayServices();
    int (*readBrightness)(uint32_t, float *) = framework ? dlsym(framework, "DisplayServicesGetBrightness") : NULL;
    return readBrightness ? readBrightness(display, value) : -1;
}

int GWWriteBrightness(uint32_t display, float value) {
    void *framework = displayServices();
    int (*writeBrightness)(uint32_t, float) = framework ? dlsym(framework, "DisplayServicesSetBrightness") : NULL;
    return writeBrightness ? writeBrightness(display, value) : -1;
}
