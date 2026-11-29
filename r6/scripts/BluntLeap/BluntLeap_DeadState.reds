// Bodies of NPCs killed by an impact stay lootable (since 1.2.1, D72, D73;
// one watcher per NPC since 1.2.2, D79, D81).
//
// The game bug: an NPC killed by an impact (hitting a wall or the ground
// after being sent flying, a car) can be left with an AI state that is not
// Dead. The game offers a body's loot, pick-up and takedown options only when
// that state is Dead or Unconscious (the condition NPCIncapacitatedPrereq in
// two of the game's interaction files; its only uses), so such a body offers
// none, although it is dead with loot inside. The game even sets the state
// back from Dead to Relaxed 1 to 2.5 s after such a death (seen in game
// 2026-11-24). (A wrapper on the condition cannot be compiled: it overrides a
// native function and keeps the native name.)
//
// The fix: when any NPC dies, its AI state is checked a second later, and a
// watcher on that NPC's state (the PuppetState blackboard) sets it back to
// Dead whenever the game changes it to anything but Dead or Unconscious.
// Ordinary deaths are Dead by then and are not touched. For all NPCs, as the
// game bug is not limited to the ones this mod throws.
//
// Each watcher is kept on its own NPC (a field), never in a list. In 1.2.1
// all watchers sat in one list on BluntLeapSystem; NPCs dying at the same
// moment run OnDied on parallel threads and could damage that list, and the
// game crashed when it freed the list on the next save load (D79).
//
// The Nexus mod Impact Kill Looting Fix fixes the same bug by changing that
// condition in the game's files; with it installed too, this is simply not
// needed, and both together are harmless.

// Watches one dead NPC's AI high-level state.
public class BluntLeapDeadStateWatcher extends IScriptable {
  public let npc: wref<NPCPuppet>;
  public let handle: ref<CallbackHandle>;

  // Set back to Dead a moment later, not from inside the blackboard's own
  // callback.
  protected cb func OnHighLevelChanged(value: Int32) -> Bool {
    if value != EnumInt(gamedataNPCHighLevelState.Dead) && value != EnumInt(gamedataNPCHighLevelState.Unconscious) && IsDefined(this.npc) {
      BluntLeapDeadState.Schedule(this.npc, 0.05);
    };
  }
}

// A moment after an NPC died (after, in seconds): is its AI state Dead?
public class BluntLeapDeadStateCallback extends DelayCallback {
  public let npc: wref<NPCPuppet>;
  public let after: Float;

  public func Call() -> Void {
    BluntLeapDeadState.Ensure(this.npc, this.after);
  }
}

// The watcher of this NPC, kept on the NPC itself.
@addField(NPCPuppet)
public let m_bluntLeapDeadWatcher: ref<BluntLeapDeadStateWatcher>;

public abstract class BluntLeapDeadState extends IScriptable {
  // Any NPC died (ScriptedPuppet.OnDied, BluntLeap_Impact.reds): check its
  // AI state a second later, and watch it from then on.
  public final static func Watch(npc: ref<NPCPuppet>) -> Void {
    let board: ref<IBlackboard>;
    let watcher: ref<BluntLeapDeadStateWatcher>;
    if !IsDefined(npc) || IsDefined(npc.m_bluntLeapDeadWatcher) {
      return;
    };
    BluntLeapDeadState.Schedule(npc, 1.0);
    board = npc.GetPuppetStateBlackboard();
    if !IsDefined(board) {
      return;
    };
    watcher = new BluntLeapDeadStateWatcher();
    watcher.npc = npc;
    watcher.handle = board.RegisterListenerInt(GetAllBlackboardDefs().PuppetState.HighLevel, watcher, n"OnHighLevelChanged");
    npc.m_bluntLeapDeadWatcher = watcher;
  }

  public final static func Schedule(npc: wref<NPCPuppet>, after: Float) -> Void {
    let callback: ref<BluntLeapDeadStateCallback>;
    if !IsDefined(npc) {
      return;
    };
    callback = new BluntLeapDeadStateCallback();
    callback.npc = npc;
    callback.after = after;
    GameInstance.GetDelaySystem(npc.GetGame()).DelayCallback(callback, after, false);
  }

  // If the dead NPC's AI state is neither Dead nor Unconscious, set it to
  // Dead on its blackboard, where the body options' condition reads it. For
  // thrown NPCs the 1 s check logs the state.
  public final static func Ensure(npc: wref<NPCPuppet>, after: Float) -> Void {
    let state: gamedataNPCHighLevelState;
    let board: ref<IBlackboard>;
    let system: ref<BluntLeapSystem>;
    let name: String;
    let thrown: Bool;
    if !IsDefined(npc) || !npc.IsDead() {
      return;
    };
    system = BluntLeapSystem.Get(npc.GetGame());
    thrown = IsDefined(system) && system.IsThrownNpc(npc);
    state = npc.GetHighLevelStateFromBlackboard();
    name = EnumValueToString("gamedataNPCHighLevelState", Cast<Int64>(EnumInt(state)));
    if Equals(state, gamedataNPCHighLevelState.Dead) || Equals(state, gamedataNPCHighLevelState.Unconscious) {
      if thrown && after >= 1.0 {
        system.Log("Thrown NPC #" + BluntLeapSystem.ShortId(npc.GetEntityID()) + " " + FloatToStringPrec(after, 0) + " s after its death: AI state " + name);
      };
      return;
    };
    board = npc.GetPuppetStateBlackboard();
    if !IsDefined(board) {
      return;
    };
    board.SetInt(GetAllBlackboardDefs().PuppetState.HighLevel, EnumInt(gamedataNPCHighLevelState.Dead));
    if IsDefined(system) {
      system.Log("NPC #" + BluntLeapSystem.ShortId(npc.GetEntityID()) + (thrown ? " (thrown)" : "") + (after >= 1.0 ? " " + FloatToStringPrec(after, 0) + " s after its death" : " (dead, the game changed its state)") + ": AI state " + name + ", set to Dead, so its body can be looted and picked up");
    };
  }
}
