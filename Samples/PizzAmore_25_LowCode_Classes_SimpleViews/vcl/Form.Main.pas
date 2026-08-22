unit Form.Main;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Vcl.ExtCtrls, iORM, iORM.Attributes, iORM.CommonTypes, iORM.DBBuilder.Interfaces, iORM.DB.ConnectionDef,
  iORM.Abstraction.VCL, iORM.MVVM.Interfaces, iORM.MVVM.ViewContextProvider, iORM.StdActions.CloseQueryRepeater, System.Actions, Vcl.ActnList,
  iORM.StdActions.Vcl, iORM.DB.AccessLayer.FireDAC.ConnectionDef.SQLite, iORM.DB.AccessLayer.FireDAC.ConnectionDef.Firebird, iORM.DB.ConnectionDef.HTTP, iORM.ConnectionDef;

type
  TMainForm = class(TForm)
    ButtonOrders: TButton;
    ButtonCustomers: TButton;
    ButtonPizzas: TButton;
    ImagePizza: TImage;
    LabelTitlePizz: TLabel;
    LabelTitleAmore: TLabel;
    Shape1: TShape;
    ioVCL1: TioVCL;
    SQLiteConn: TioFireDACSQLiteConnectionDef;
    ActionList1: TActionList;
    acQuit: TioBSCloseQuery;
    ButtonQuit: TButton;
    acShowCustomers: TioBSShowOrSelect;
    acShowPizzas: TioBSShowOrSelect;
    acShowOrders: TioBSShowOrSelect;
    HttpConn: TioHttpConnectionDef;
    ButtonIngredients: TButton;
    acShowIngredients: TioBSShowOrSelect;
    ButtonSynchroLogs: TButton;
    acShowSynchroLogs: TioBSShowOrSelect;
    FirebirdConn: TioFireDACFirebirdConnectionDef;
    procedure SQLiteConnAfterCreateOrAlterDB(const Sender: TioCustomConnectionDef; const ADBStatus: TioDBBuilderStatus; const AScript,
      AWarnings: TStrings);
    procedure SQLiteConnBeforeCreateOrAlterDB(const Sender: TioCustomConnectionDef; const ADBStatus: TioDBBuilderStatus; const AScript, AWarnings: TStrings;
      var AAbort: Boolean);
    procedure FirebirdConnBeforeCreateOrAlterDB(const Sender: TioCustomConnectionDef; const ADBStatus: TioDBBuilderStatus; const AScript, AWarnings: TStrings;
      var AAbort: Boolean);
    procedure FirebirdConnAfterCreateOrAlterDB(const Sender: TioCustomConnectionDef; const ADBStatus: TioDBBuilderStatus; const AScript, AWarnings: TStrings);
    procedure ImagePizzaMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
  private
    procedure BuildCreateSQLScript(const AConnectionDefName: string; const AScript: IioDBBuilderSQLScript);
    procedure SaveDBSQLScripts;
  public
  end;

var
  MainForm: TMainForm;

implementation

uses
  iORM.DBBuilder.Factory,
  Utils.SampleData;

{$R *.dfm}

procedure TMainForm.BuildCreateSQLScript(const AConnectionDefName: string; const AScript: IioDBBuilderSQLScript);
var
  LDBBuilder: IioDBBuilderEngine;
begin
  LDBBuilder := TioDBBuilderFactory.NewEngine(AConnectionDefName);
  LDBBuilder.Analyze(True);
  LDBBuilder.BuildCreateDBSqlScript(AScript);
end;

procedure TMainForm.FirebirdConnAfterCreateOrAlterDB(const Sender: TioCustomConnectionDef; const ADBStatus: TioDBBuilderStatus; const AScript, AWarnings: TStrings);
begin
  TSampleData.CheckForSampleDataCreation;
end;

procedure TMainForm.FirebirdConnBeforeCreateOrAlterDB(const Sender: TioCustomConnectionDef; const ADBStatus: TioDBBuilderStatus; const AScript, AWarnings: TStrings;
      var AAbort: Boolean);
var
  LFileName: string;
begin
  LFileName := ExtractFileName(ParamStr(0));
  Insert('_Fb', LFileName, Pos('.', LFileName));

  AScript.SaveToFile(ChangeFileExt(LFileName, '.sql'));
end;

procedure TMainForm.ImagePizzaMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if ([ssShift, ssCtrl] * Shift) = [ssShift, ssCtrl] then
    SaveDBSQLScripts;
end;

procedure TMainForm.SaveDBSQLScripts;
var
  LScript: IioDBBuilderSqlScript;
  LFileName: string;
begin
  // Firebird SQL
  LScript := TioDBBuilderFactory.NewSqlScript;

  BuildCreateSQLScript(FirebirdConn.Name, LScript);

  LFileName := ExtractFileName(ParamStr(0));
  Insert('_Fb_Create', LFileName, Pos('.', LFileName));

  LScript.SQL.SaveToFile(ChangeFileExt(LFileName, '.sql'));

  // SqLite SQL
  LScript := TioDBBuilderFactory.NewSqlScript;

  BuildCreateSQLScript(SQLiteConn.Name, LScript);

  LFileName := ExtractFileName(ParamStr(0));
  Insert('_SqLite_Create', LFileName, Pos('.', LFileName));

  LScript.SQL.SaveToFile(ChangeFileExt(LFileName, '.sql'));
end;

procedure TMainForm.SQLiteConnAfterCreateOrAlterDB(const Sender: TioCustomConnectionDef; const ADBStatus: TioDBBuilderStatus; const AScript,
      AWarnings: TStrings);
begin
  TSampleData.CheckForSampleDataCreation;
end;

procedure TMainForm.SQLiteConnBeforeCreateOrAlterDB(const Sender: TioCustomConnectionDef; const ADBStatus: TioDBBuilderStatus; const AScript, AWarnings: TStrings;
      var AAbort: Boolean);
var
  LFileName: string;
begin
  LFileName := ExtractFileName(ParamStr(0));
  Insert('_SqLite', LFileName, Pos('.', LFileName));

  AScript.SaveToFile(ChangeFileExt(LFileName, '.sql'));
end;

end.
