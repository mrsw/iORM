unit iORM.DB.Script.Interfaces;

interface


type
  // Interfaccia per la classe che esegue script sul DB (usato dal DBBuilder)
  IioScript = interface
    ['{DF0FA3CE-233A-454E-A501-4FFDAE0CD713}']
    function Execute: boolean;
  end;


implementation

end.
