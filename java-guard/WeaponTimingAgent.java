import java.lang.classfile.ClassFile;
import java.lang.classfile.ClassTransform;
import java.lang.classfile.CodeBuilder;
import java.lang.classfile.CodeTransform;
import java.lang.classfile.Instruction;
import java.lang.classfile.Opcode;
import java.lang.classfile.instruction.FieldInstruction;
import java.lang.constant.ClassDesc;
import java.lang.constant.ConstantDescs;
import java.lang.constant.MethodTypeDesc;
import java.lang.instrument.ClassFileTransformer;
import java.lang.instrument.Instrumentation;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.ProtectionDomain;
import java.util.concurrent.atomic.AtomicInteger;
import se.krka.kahlua.vm.JavaFunction;
import se.krka.kahlua.vm.KahluaTable;
import zombie.Lua.LuaManager;

public final class WeaponTimingAgent {
    private static final String TARGET = "zombie/core/skinnedmodel/animation/AnimationTrack";
    private static final String LUA_MANAGER = "zombie/Lua/LuaManager";
    private static final ClassDesc TRACK = ClassDesc.ofInternalName(TARGET);
    private static final ClassDesc TIMING = ClassDesc.of("WeaponTiming");
    private static final ClassDesc AGENT = ClassDesc.of("WeaponTimingAgent");
    private static final ClassDesc FLOAT = ConstantDescs.CD_float;
    private static volatile boolean animationPatched;

    public static void premain(String profileArgument, Instrumentation instrumentation) {
        if (profileArgument == null || profileArgument.isBlank()) {
            System.out.println("[RFTTiming] Disabled: a playtest profile path is required.");
            return;
        }
        var profile = Path.of(profileArgument).toAbsolutePath().normalize();
        if (!Files.isRegularFile(profile.resolve("rft-050-isolated-profile"))
                && !Files.isRegularFile(profile.resolve("LocalTools/FastReloading050/original-save-approved"))) {
            System.out.println("[RFTTiming] Disabled: no playtest opt-in for this profile.");
            return;
        }
        instrumentation.addTransformer(new ClassFileTransformer() {
            @Override
            public byte[] transform(ClassLoader loader, String name, Class<?> redef,
                                    ProtectionDomain domain, byte[] bytes) {
                if (redef != null || (!TARGET.equals(name) && !LUA_MANAGER.equals(name))) return null;
                try {
                    if (LUA_MANAGER.equals(name)) return patchLuaInit(bytes);
                    var patched = patch(bytes);
                    animationPatched = true;
                    System.out.println("[RFTTiming] B42 animation guard installed.");
                    return patched;
                } catch (Exception error) {
                    System.out.println("[RFTTiming] Disabled: " + error);
                    return null;
                }
            }
        });
    }

    public static void registerLuaGuard() {
        bindLuaGuard(LuaManager.env);
    }

    static void bindLuaGuard(KahluaTable env) {
        if (env != null) {
            env.rawset("RFT050TimingReady", (JavaFunction) (frame, argc) ->
                frame.push(animationPatched && WeaponTiming.observedTrackTick));
        }
    }

    static byte[] patchLuaInit(byte[] bytes) {
        var calls = new AtomicInteger();
        var cf = ClassFile.of();
        byte[] patched = cf.transformClass(cf.parse(bytes), ClassTransform.transformingMethodBodies(
            m -> m.methodName().equalsString("init") && m.methodType().equalsString("()V"),
            (b, element) -> {
                if (element instanceof Instruction instruction && instruction.opcode() == Opcode.RETURN) {
                    calls.incrementAndGet();
                    b.invokestatic(AGENT, "registerLuaGuard", MethodTypeDesc.of(ConstantDescs.CD_void));
                }
                b.with(element);
            }));
        if (calls.get() != 1) throw new IllegalStateException("Unexpected Lua init shape: " + calls);
        return patched;
    }

    static byte[] patch(byte[] bytes) {
        var start = new AtomicInteger();
        var fade = new AtomicInteger();
        var code = new CodeTransform() {
            @Override
            public void atStart(CodeBuilder b) {
                start.incrementAndGet();
                b.aload(0).fload(1)
                    .invokestatic(TIMING, "boundedAdvance", MethodTypeDesc.of(FLOAT, TRACK, FLOAT))
                    .fstore(1);
            }

            @Override
            public void accept(CodeBuilder b, java.lang.classfile.CodeElement element) {
                if (element instanceof FieldInstruction field
                        && field.opcode() == Opcode.GETFIELD
                        && field.owner().asSymbol().equals(TRACK)
                        && field.name().equalsString("earlyBlendOutTime")
                        && field.type().equalsString("F")) {
                    fade.incrementAndGet();
                    b.invokestatic(TIMING, "fadeLeadSeconds", MethodTypeDesc.of(FLOAT, TRACK));
                } else {
                    b.with(element);
                }
            }
        };
        var cf = ClassFile.of();
        byte[] patched = cf.transformClass(cf.parse(bytes),
            ClassTransform.transformingMethodBodies(
                m -> m.methodName().equalsString("tickCurrentTimeInternal")
                    && m.methodType().equalsString("(F)V"), code));
        if (start.get() != 1 || fade.get() != 1) {
            throw new IllegalStateException("Unexpected animation code shape: " + start + "/" + fade);
        }
        return patched;
    }
}
