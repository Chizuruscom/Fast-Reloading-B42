import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import zombie.characters.IsoPlayer;
import zombie.core.skinnedmodel.animation.AnimationTrack;
import zombie.core.skinnedmodel.advancedanimation.IAnimationVariableSource;

public final class WeaponTiming {
    private static final Set<String> REPORTED = ConcurrentHashMap.newKeySet();
    private static final float MAX_CLIP_STEP = 0.40f;
    private static final float MAX_EARLY_LEAD = 0.45f;
    static volatile boolean observedTrackTick;

    private static IAnimationVariableSource guardedSource(AnimationTrack track) {
        var layer = track.animLayer;
        if (layer == null || !track.hasClip() || !"actions".equalsIgnoreCase(layer.getCurrentStateName())) {
            return null;
        }
        var variables = layer.getVariableSource();
        return variables instanceof IsoPlayer player && player.isLocalPlayer()
                && variables.getVariableBoolean("RFTGunTimingActive") ? variables : null;
    }

    // Bound the distance covered by a slow frame, not the selected tier or global game time.
    // Time-tracked magazine loops get the corresponding guard at their Lua phase source.
    public static float boundedAdvance(AnimationTrack track, float scaledStep) {
        if (!observedTrackTick) observedTrackTick = true;
        if (track.trackTimeToVariable != null && !track.trackTimeToVariable.isEmpty()) return scaledStep;
        if (guardedSource(track) == null) return scaledStep;
        float duration = track.getDuration();
        if (!Float.isFinite(duration) || duration <= 0.0f || !Float.isFinite(scaledStep)) return scaledStep;
        float limit = duration * MAX_CLIP_STEP;
        if (scaledStep <= limit) return scaledStep;
        report("step-limit", track, scaledStep, limit);
        return limit;
    }

    public static float fadeLeadSeconds(AnimationTrack track) {
        float originalLead = track.earlyBlendOutTime;
        var source = guardedSource(track);
        if (source == null || originalLead <= 0.0f) return originalLead;
        float duration = track.getDuration();
        float effectiveSpeed = track.getSpeedDelta();
        float referenceSpeed = source.getVariableFloat("RFTGunTimingBaseSpeed", effectiveSpeed);
        if (!Float.isFinite(duration) || duration <= 0.0f
                || !Float.isFinite(effectiveSpeed) || effectiveSpeed <= 0.0f
                || !Float.isFinite(referenceSpeed) || referenceSpeed <= 0.0f) return originalLead;

        // Preserve the native fade point on the clip timeline. Translate back using the
        // actual track speed, which may include a multiplier applied after our Lua hook.
        float desiredClipLead = Math.min(originalLead * referenceSpeed, duration * MAX_EARLY_LEAD);
        float adjustedLead = desiredClipLead / effectiveSpeed;
        report("fade", track, originalLead, adjustedLead);
        return adjustedLead;
    }

    private static void report(String operation, AnimationTrack track, float before, float after) {
        float speed = track.getSpeedDelta();
        var key = operation + "/" + track.getName() + "/" + Math.round(speed * 100);
        if (REPORTED.add(key)) {
            System.out.printf(java.util.Locale.ROOT,
                "[RFTTiming] %s track=%s effective=%.3f duration=%.3f before=%.4f after=%.4f%n",
                operation, track.getName(), speed, track.getDuration(), before, after);
        }
    }
}
