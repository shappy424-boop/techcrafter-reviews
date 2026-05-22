// Minimal admin types for the tech review website
import Common "common";

module {
  public type AdminRecord = {
    principal : Common.UserId;
    addedAt : Common.Timestamp;
  };
};

