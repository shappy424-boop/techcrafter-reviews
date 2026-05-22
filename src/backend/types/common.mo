// Cross-cutting shared types for the tech review website
module {
  public type UserId = Principal;
  public type Timestamp = Int; // nanoseconds

  public type Result<T, E> = { #ok : T; #err : E };

  public type Error = {
    #notFound;
    #notAuthorized;
    #alreadyExists;
    #invalidInput;
    #other : Text;
  };
};
