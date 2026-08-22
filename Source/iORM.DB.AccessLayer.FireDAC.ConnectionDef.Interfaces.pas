unit iORM.DB.AccessLayer.FireDAC.ConnectionDef.Interfaces;

interface

uses
  FireDAC.Stan.Intf

  ;


type
  // -Classe per il connection manager che funge da repository dei parametri di tutte
  // connessioni e da gestore del connection pooling
  // -Interfaccia per oggetti contenenti i parametri di una connessione da inserire
  // nel connection manager
  // In pratica utilizzo l'interfaccia "IFDStanConnectionDef" fornita da FireDAC
  IIoConnectionDef = IFDStanConnectionDef;


implementation

end.
