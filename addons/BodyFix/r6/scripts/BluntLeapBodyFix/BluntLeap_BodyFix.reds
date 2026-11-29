// Battering Ram (Blunt Leap): optional add-on "Lootable impact kills".
// Needs Battering Ram 1.2.2 or later (it writes its log lines through it).
//
// The game bug: an NPC killed by an impact (hitting a wall or the ground
// after being sent flying, a car) can be left with an AI state that is not
// Dead. The game offers a body's loot, pick-up and takedown options only when
// that state is Dead or Unconscious (the condition NPCIncapacitatedPrereq in
// two of the game's interaction files), so such a body offers none, although
// it is dead with loot inside. The game even sets the state back from Dead
// to Relaxed 1 to 2.5 s after such a death (seen in game 2026-11-24).
//
// The fix: when any NPC dies, its AI state is checked a second later, and a
// watcher on that NPC's state sets it back to Dead whenever the game changes
// it to anything but Dead or Unconscious. Each watcher is kept on its own NPC
// (a field added to NPCPuppet), never in a list shared between threads. In
// Battering Ram 1.2.1 this fix was part of the mod and kept its watchers in
// one list on the mod's system; NPCs dying at the same moment are handled on
// parallel threads and could damage that list, and the game then crashed on
// the next save load (D79, D80 in the repository's DESIGN-NOTES).
//
// Not needed with the Nexus mod Impact Kill Looting Fix, which fixes the same
// game bug by changing that condition in the game's files. Both together are
// harmless: with it, the condition no longer reads the AI state at all.

// Watches one dead NPC's AI high-level state (the PuppetState blackboard).
public class BluntLeapBodyFixWatcher extends IScriptable {
  public let npc: wref<NPCPuppet>;
  public let handle: ref<CallbackHandle>;

  // Set back to Dead a moment later, not from inside the blackboard's own
  // callback.
  protected cb func OnHighLevelChanged(value: Int32) -> Bool {
    if value != EnumInt(gamedataNPCHighLevelState.Dead) && value != EnumInt(gamedataNPCHighLevelState.Unconscious) && IsDefined(this.npc) {
      BluntLeapBodyFix.Schedule(this.npc, 0.05);
    };
  }
}

// A moment after an NPC died (after, in seconds): is its AI state Dead?
public class BluntLeapBodyFixCallback extends DelayCallback {
  public let npc: wref<NPCPuppet>;
  public let after: Float;

  public func Call() -> Void {
    BluntLeapBodyFix.Ensure(this.npc, this.after);
  }
}

public abstract class BluntLeapBodyFix extends IScriptable {
  public final static func Schedule(npc: wref<NPCPuppet>, after: Float) -> Void {
    let callback: ref<BluntLeapBodyFixCallback>;
    if !IsDefined(npc) {
      return;
    };
    callback = new BluntLeapBodyFixCallback();
    callback.npc = npc;
    callback.after = after;
    GameInstance.GetDelaySystem(npc.GetGame()).DelayCallback(callback, after, false);
  }

  // If the dead NPC's AI state is neither Dead nor Unconscious, set it to
  // Dead, where the body options' condition reads it. Ordinary deaths are
  // Dead by then and are not touched.
  public final static func Ensure(npc: wref<NPCPuppet>, after: Float) -> Void {
    let state: gamedataNPCHighLevelState;
    let board: ref<IBlackboard>;
    let system: ref<BluntLeapSystem>;
    let name: String;
    if !IsDefined(npc) || !npc.IsDead() {
      return;
    };
    state = npc.GetHighLevelStateFromBlackboard();
    if Equals(state, gamedataNPCHighLevelState.Dead) || Equals(state, gamedataNPCHighLevelState.Unconscious) {
      return;
    };
    board = npc.GetPuppetStateBlackboard();
    if !IsDefined(board) {
      return;
    };
    board.SetInt(GetAllBlackboardDefs().PuppetState.HighLevel, EnumInt(gamedataNPCHighLevelState.Dead));
    system = BluntLeapSystem.Get(npc.GetGame());
    if IsDefined(system) {
      name = EnumValueToString("gamedataNPCHighLevelState", Cast<Int64>(EnumInt(state)));
      system.Log("Lootable impact kills: NPC #" + BluntLeapSystem.ShortId(npc.GetEntityID()) + (system.IsThrownNpc(npc) ? " (thrown)" : "") + (after >= 1.0 ? " " + FloatToStringPrec(after, 0) + " s after its death" : " (dead, the game changed its state)") + ": AI state " + name + ", set to Dead, so its body can be looted and picked up");
    };
  }
}

// The watcher of this NPC, kept on the NPC itself.
@addField(NPCPuppet)
public let m_bluntLeapBodyWatcher: ref<BluntLeapBodyFixWatcher>;

// Any NPC dies: check its AI state a second later, and watch it from then on.
@wrapMethod(ScriptedPuppet)
protected func OnDied() -> Void {
  let npc: ref<NPCPuppet> = this as NPCPuppet;
  let board: ref<IBlackboard>;
  let watcher: ref<BluntLeapBodyFixWatcher>;
  wrappedMethod();
  if !IsDefined(npc) || IsDefined(npc.m_bluntLeapBodyWatcher) {
    return;
  };
  BluntLeapBodyFix.Schedule(npc, 1.0);
  board = npc.GetPuppetStateBlackboard();
  if IsDefined(board) {
    watcher = new BluntLeapBodyFixWatcher();
    watcher.npc = npc;
    watcher.handle = board.RegisterListenerInt(GetAllBlackboardDefs().PuppetState.HighLevel, watcher, n"OnHighLevelChanged");
    npc.m_bluntLeapBodyWatcher = watcher;
  };
}
