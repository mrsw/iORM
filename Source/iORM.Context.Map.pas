{
  ****************************************************************************
  *                                                                          *
  *           iORM - (interfaced ORM)                                        *
  *                                                                          *
  *           Copyright (C) 2015-2023 Maurizio Del Magno                     *
  *                                                                          *
  *           mauriziodm@levantesw.it                                        *
  *           mauriziodelmagno@gmail.com                                     *
  *           https://github.com/mauriziodm/iORM.git                         *
  *                                                                          *
  ****************************************************************************
  *                                                                          *
  * This file is part of iORM (Interfaced Object Relational Mapper).         *
  *                                                                          *
  * Licensed under the GNU Lesser General Public License, Version 3;         *
  *  you may not use this file except in compliance with the License.        *
  *                                                                          *
  * iORM is free software: you can redistribute it and/or modify             *
  * it under the terms of the GNU Lesser General Public License as published *
  * by the Free Software Foundation, either version 3 of the License, or     *
  * (at your option) any later version.                                      *
  *                                                                          *
  * iORM is distributed in the hope that it will be useful,                  *
  * but WITHOUT ANY WARRANTY; without even the implied warranty of           *
  * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the            *
  * GNU Lesser General Public License for more details.                      *
  *                                                                          *
  * You should have received a copy of the GNU Lesser General Public License *
  * along with iORM.  If not, see <http://www.gnu.org/licenses/>.            *
  *                                                                          *
  ****************************************************************************
}
unit iORM.Context.Map;

interface

uses
  iORM.CommonTypes, iORM.Context.Table.Interfaces,
  iORM.Context.Properties.Interfaces, System.Rtti,
  iORM.Context.Map.Interfaces, iORM.DependencyInjection.Implementers;

type

  TioMap = class(TInterfacedObject, IioMap)
  strict private
    FClassRef: TioClassRef;
    FDIContainerImplementersItem: TioDIContainerImplementersItem;
    FProperties: IioProperties;
    FRttiContext: TRttiContext;
    FRttiType: TRttiInstanceType;
    FTable: IioTable;
    FTrueClassVirtualMap: IioMap;
  public
    constructor Create(AClassRef:TioClassRef; ARttiContext:TRttiContext; ARttiType:TRttiInstanceType; ATable:IioTable; AProperties:IioProperties); overload;
    function BlobFieldExists: Boolean;
    function GetClassName: String;
    function GetClassRef: TioClassRef;
    function GetProperties: IioProperties;
    function GetTable: IioTable;
    function RttiContext: TRttiContext;
    function RttiType: TRttiInstanceType;
    function TrueClass: IioTrueClass;
    // DIContainerImplementersItem reference
    function GetDIContainerImplementersItem: TioDIContainerImplementersItem;
    procedure SetDIContainerImplementersItem(const AValue:TioDIContainerImplementersItem);
    /// This method build the part of the true class virtual map related to this class
    procedure BuildTrueClassVirtualMap;
    /// This method adds the properties of this class to the TrueClassVirtualMaps of its ancestors mapped on the same table and connection
    procedure CopyPropertiesToAncestorsTrueClassVirtualMaps;
    /// Duplicate itself as a new TrueClassVirtualMap
    function DuplicateToTrueClassMap: IioMap;
    /// Get the relative TrueClassVirtualMap mapped on the same table and connection
    function GetTrueClassVirtualMap: IioMap;
    /// This method return true if it's a TrueClassVirtualMap, false otherwise.
    ///  Note: I could not simply check if the private field FTrueClassVirtualMap was assigned or not because
    ///         at the point where I need this functionality it could be a nil also in the parent base class.
    function IsTrueClassVirtualMap: Boolean; virtual;
    /// This method return true if it's a SiblingClassesVirtualMap, false otherwise
    function IsSiblingClassesVirtualMap: Boolean; virtual;
    /// The names of the sibling classes of a SiblingClassesVirtualMap, empty for the other maps
    function GetSiblingClassNames: TArray<String>; virtual;
  end;

  TioTrueClassVirtualMap = class(TioMap)
  public
    /// This method return true if it's a TrueClassVirtualMap, false otherwise
    function IsTrueClassVirtualMap: Boolean; override;
  end;

  // Virtual map of the sibling classes that implement the same interface on the same table and connection without a
  //  common mapped ancestor: it has the properties of all of them, so a load by that interface runs one query
  //  (global order by and limit) and every row is then loaded with the map of its own true class.
  //  It has the class reference and the table of the first sibling class.
  TioSiblingClassesVirtualMap = class(TioTrueClassVirtualMap)
  strict private
    FSiblingClassNames: TArray<String>;
  public
    constructor Create(const AFirstSiblingMap: IioMap; const ASiblingClassNames: TArray<String>); overload;
    function GetSiblingClassNames: TArray<String>; override;
    function IsSiblingClassesVirtualMap: Boolean; override;
  end;

implementation

uses
  iORM.Context.Container, iORM.Context.Properties;

{ TioMap }

function TioMap.BlobFieldExists: Boolean;
begin
  Result := FProperties.BlobFieldExists;
end;

function TioMap.TrueClass: IioTrueClass;
begin
  Result := FTable.GetTrueClass;
end;

procedure TioMap.CopyPropertiesToAncestorsTrueClassVirtualMaps;
var
  LCurrentRttiInstanceType: TRttiInstanceType;
  LCurrentMap: IioMap;
begin
  LCurrentRttiInstanceType := FRttiType.BaseType;
  // Loop for all the ancestor classes (up to TObject): the properties of this class are added to the
  //  TrueClassVirtualMap of every ancestor entity mapped on the same table and connection, because a
  //  load by that ancestor can return objects of this class. The ancestors that are not entities
  //  (e.g. an abstract common ancestor without the ioEntity attribute) are skipped.
  while LCurrentRttiInstanceType <> nil do
  begin
    if TioMapContainer.Exist(LCurrentRttiInstanceType.Name) then
    begin
      LCurrentMap := TioMapContainer.GetMap(LCurrentRttiInstanceType.Name, False);
      if (LCurrentMap.GetTable.TableName = FTable.TableName) and (LCurrentMap.GetTable.GetConnectionDefName = FTable.GetConnectionDefName) then
        FProperties.CopyPropertiesToTrueClassVirtualMap(LCurrentMap.GetTrueClassVirtualMap.GetProperties);
    end;
    LCurrentRttiInstanceType := LCurrentRttiInstanceType.BaseType;
  end;
end;

procedure TioMap.BuildTrueClassVirtualMap;
begin
  // Every entity has its own TrueClassVirtualMap: its own properties first, then (added later by
  //  CopyPropertiesToAncestorsTrueClassVirtualMaps of each descendant) the properties of its
  //  descendants mapped on the same table and connection. So a property name is always resolved on
  //  the class the load is for, even when descendants on other branches of the hierarchy have a
  //  property with the same name mapped on a different field.
  FTrueClassVirtualMap := TioMapContainer.AddTrueClassVirtualMap(Self);
  FProperties.CopyPropertiesToTrueClassVirtualMap(FTrueClassVirtualMap.GetProperties);
end;

constructor TioMap.Create(AClassRef: TioClassRef; ARttiContext: TRttiContext; ARttiType: TRttiInstanceType; ATable: IioTable; AProperties: IioProperties);
begin
  inherited Create;
  FClassRef := AClassRef;
  FRttiContext := ARttiContext;
  FRttiType := ARttiType;
  FTable := ATable;
  FTrueClassVirtualMap := nil;
  // Set properties
  FProperties := AProperties;
  FProperties.SetTable(FTable);
end;

function TioMap.DuplicateToTrueClassMap: IioMap;
begin
  Result := TioTrueClassVirtualMap.Create(FClassRef, FRttiContext, FRttiType, FTable.DuplicateForTrueClassMap, TioProperties.Create);
  Result.SetDIContainerImplementersItem(FDIContainerImplementersItem);
end;

function TioMap.GetClassName: String;
begin
  Result := FClassRef.ClassName;
end;

function TioMap.GetClassRef: TioClassRef;
begin
  Result := FClassRef;
end;

function TioMap.GetDIContainerImplementersItem: TioDIContainerImplementersItem;
begin
  Result := FDIContainerImplementersItem;
end;

function TioMap.GetProperties: IioProperties;
begin
  Result := FProperties;
end;

function TioMap.GetTable: IioTable;
begin
  Result := FTable;
end;

function TioMap.GetTrueClassVirtualMap: IioMap;
begin
  Result := FTrueClassVirtualMap;
end;

function TioMap.GetSiblingClassNames: TArray<String>;
begin
  Result := [];
end;

function TioMap.IsSiblingClassesVirtualMap: Boolean;
begin
  Result := False;
end;

function TioMap.IsTrueClassVirtualMap: Boolean;
begin
  Result := False;
end;

function TioMap.RttiContext: TRttiContext;
begin
  Result := FRttiContext;
end;

function TioMap.RttiType: TRttiInstanceType;
begin
  Result := FRttiType;
end;

procedure TioMap.SetDIContainerImplementersItem(const AValue: TioDIContainerImplementersItem);
begin
  FDIContainerImplementersItem := AValue;
end;

{ TioTrueClassVirtualMap }

function TioTrueClassVirtualMap.IsTrueClassVirtualMap: Boolean;
begin
  Result := True;
end;

{ TioSiblingClassesVirtualMap }

constructor TioSiblingClassesVirtualMap.Create(const AFirstSiblingMap: IioMap; const ASiblingClassNames: TArray<String>);
begin
  inherited Create(AFirstSiblingMap.GetClassRef, AFirstSiblingMap.RttiContext, AFirstSiblingMap.RttiType,
    AFirstSiblingMap.GetTable.DuplicateForTrueClassMap, TioProperties.Create);
  SetDIContainerImplementersItem(AFirstSiblingMap.GetDIContainerImplementersItem);
  FSiblingClassNames := ASiblingClassNames;
end;

function TioSiblingClassesVirtualMap.GetSiblingClassNames: TArray<String>;
begin
  Result := FSiblingClassNames;
end;

function TioSiblingClassesVirtualMap.IsSiblingClassesVirtualMap: Boolean;
begin
  Result := True;
end;

end.
