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
unit iORM.DB.AccessLayer.Interfaces;

interface

uses
  System.Classes,

  iORM.AccessLayer.Interfaces,
  iORM.Connection.Interfaces,
  iORM.DB.Connection.Interfaces,
  iORM.DB.Query.Interfaces,
  iORM.DB.Script.Interfaces

  ;

type

  IioDBAccessLayer = interface(IioAccessLayer)
    ['{D42896D9-953B-4DDC-AF12-8EF86FAF5D1C}']
    function NewConnection(const AConnectionName: string): IioConnectionDB;
    function NewProbeConnection(const AConnectionName: string): IioConnectionDB;
    function NewQuery(const AConnection: IioConnectionDB): IioQuery;
    function NewScript(const AConnection: IioConnection; const AScript: TStrings): IioScript;
  end;

implementation

end.
