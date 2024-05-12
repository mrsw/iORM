unit iORM.Http.Connection.Interfaces;

interface

uses
  iORM.Connection.Interfaces,
  iORM.Http.Interfaces
  ;

type
  IioConnectionHttp = interface(IioConnection)
    ['{E29F952A-E7E5-44C7-A3BE-09C4F2939060}']
    procedure Execute(const AResource: String);
    // ioRequestBody property
    function GetRequestBody: IioHttpRequestBody;
    property RequestBody: IioHttpRequestBody read GetRequestBody;
    // ioResponseBody property
    function GetResponseBody: IioHttpResponseBody;
    property ResponseBody: IioHttpResponseBody read GetResponseBody;
  end;

implementation

end.
