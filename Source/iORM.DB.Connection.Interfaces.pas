unit iORM.DB.Connection.Interfaces;

interface

uses
  iORM.Connection.Interfaces,
//  iORM.DB.ConnectionInfo.Interfaces,
  iORM.DB.Interfaces

  ;



type
  IioConnectionDB = interface(IioConnection)
    ['{997CFE22-031A-468A-BF67-E076C43DC0E2}']
    function GetConnection: TioInternalSqlConnection;
//    function GetDBConnectionInfo: IioDBConnectionInfo;
//    function QueryContainer: IioQueryContainer;
//    function TryGetQuery(AQueryIdentity:String; out ResultQuery:IioQuery): Boolean;
//    procedure AddQuery(AQueryIdentity:String; AQuery:IioQuery);
    procedure CleanQueryConnectionsRef;
    function LastTransactionTimestamp: TDateTime;
    procedure LastTransactionTimestampReset;
    function DatabaseExists: Boolean;
    procedure CreateDatabase;
  end;


implementation

end.
